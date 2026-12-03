# frozen_string_literal: true

require "timeout"

module McpTools
  # Production rails-runner style eval over MCP (admin OAuth). No dry-run / no rollback.
  module RunRuby
    class Run < Base
      tool_name "run_ruby"
      description <<~DESC.squish
        Evaluate Ruby in the live Rails app process (production DB), like
        `bin/kamal app exec --reuse "bin/rails runner '…'"`. FULL PRODUCTION EVAL —
        no dry-run, no transaction rollback sandbox; side effects persist. Captures
        stdout, stderr, and the last expression's inspect. Hard timeout ~30s;
        oversized output is truncated. Admin OAuth only; each call is audited.
      DESC

      input_schema(
        properties: {
          code: {
            type: "string",
            description: "Ruby source to eval in the Rails app (same trust as Kamal rails runner)"
          }
        },
        required: [ "code" ]
      )

      class_attribute :timeout_seconds, instance_accessor: false, default: 30
      class_attribute :max_output_bytes, instance_accessor: false, default: 64_000
      class_attribute :max_code_bytes, instance_accessor: false, default: 100_000

      class << self
        def call(code:, server_context:)
          with_admin(server_context) do |user|
            execute!(user, code.to_s)
          end
        end

        private

        def execute!(user, code)
          raise ArgumentError, "code is required" if code.strip.empty?
          raise ArgumentError, "code exceeds #{max_code_bytes} bytes" if code.bytesize > max_code_bytes

          started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          status = "ok"
          error_class = error_message = nil
          stdout_s = stderr_s = ""
          result_inspect = nil

          begin
            Timeout.timeout(timeout_seconds) do
              Rails.application.executor.wrap(source: "mcp.run_ruby") do
                stdout_s, stderr_s, result_inspect = capture_eval(code)
              end
            end
          rescue Timeout::Error
            status = "timeout"
            error_class = "Timeout::Error"
            error_message = "Execution exceeded #{timeout_seconds}s"
            reset_db_connection!
          rescue Exception => e
            raise if fatal?(e)

            status = "error"
            error_class = e.class.name
            error_message = e.message.to_s
            reset_db_connection!
          end

          duration_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round
          stdout_out, stdout_truncated = truncate_output(stdout_s)
          stderr_out, stderr_truncated = truncate_output(stderr_s)
          result_out, result_truncated = truncate_output(result_inspect.to_s)
          digest = Digest::SHA256.hexdigest([ stdout_out, stderr_out, result_out ].join("\0"))

          audit!(
            user:,
            code:,
            status:,
            error_class:,
            error_message:,
            stdout_s:,
            stderr_s:,
            result_inspect:,
            digest:,
            duration_ms:
          )

          payload = {
            status:,
            stdout: stdout_out,
            stderr: stderr_out,
            result: result_out,
            truncated: {
              stdout: stdout_truncated,
              stderr: stderr_truncated,
              result: result_truncated
            },
            duration_ms:,
            warning: "FULL PRODUCTION EVAL — mutates live data; no dry-run or rollback."
          }
          payload[:error] = { class: error_class, message: error_message } if status != "ok"

          if status == "ok"
            json(payload)
          else
            MCP::Tool::Response.new([ { type: "text", text: JSON.pretty_generate(payload) } ], error: true)
          end
        end

        def capture_eval(code)
          out = StringIO.new
          err = StringIO.new
          result = nil
          original_out, original_err = $stdout, $stderr
          $stdout = out
          $stderr = err
          begin
            # Fresh binding per call so locals do not leak across MCP requests in a Puma worker.
            bind = Object.new.instance_eval { binding }
            result = bind.eval(code, "(mcp run_ruby)", 1)
          ensure
            $stdout = original_out
            $stderr = original_err
          end
          [ out.string, err.string, result.inspect ]
        end

        def truncate_output(text)
          text = text.to_s
          return [ text, false ] if text.bytesize <= max_output_bytes

          sliced = text.byteslice(0, max_output_bytes).to_s.scrub("")
          [ "#{sliced}\n…(truncated)", true ]
        end

        def audit!(user:, code:, status:, error_class:, error_message:, stdout_s:, stderr_s:, result_inspect:, digest:, duration_ms:)
          McpRubyRun.create!(
            user:,
            code:,
            code_bytes: code.bytesize,
            status:,
            error_class:,
            error_message: error_message&.truncate(2_000),
            stdout_bytes: stdout_s.to_s.bytesize,
            stderr_bytes: stderr_s.to_s.bytesize,
            result_bytes: result_inspect.to_s.bytesize,
            output_digest: digest,
            duration_ms:
          )
        rescue StandardError => e
          Rails.logger.error("[mcp run_ruby] audit failed: #{e.class}: #{e.message}")
        end

        def reset_db_connection!
          ActiveRecord::Base.connection_handler.clear_active_connections!(:all)
        rescue StandardError => e
          Rails.logger.error("[mcp run_ruby] connection reset failed: #{e.class}: #{e.message}")
        end

        def fatal?(error)
          error.is_a?(NoMemoryError) ||
            error.is_a?(SystemExit) ||
            error.is_a?(SignalException) ||
            error.is_a?(SystemStackError)
        end
      end
    end
  end
end
