# frozen_string_literal: true

require "test_helper"

class McpToolsRunRubyTest < ActiveSupport::TestCase
  setup do
    @admin = users(:admin_user)
    @token = issue_token_for(@admin)
    @context = Struct.new(:auth_info).new(@token)
    @original_timeout = McpTools::RunRuby::Run.timeout_seconds
    @original_max_output = McpTools::RunRuby::Run.max_output_bytes
  end

  teardown do
    McpTools::RunRuby::Run.timeout_seconds = @original_timeout
    McpTools::RunRuby::Run.max_output_bytes = @original_max_output
  end

  test "rejects missing auth" do
    response = McpTools::RunRuby::Run.call(
      code: "1 + 1",
      server_context: Struct.new(:auth_info).new(nil)
    )
    assert response.error?
    assert_match(/Unauthorized/i, response.content.first[:text])
    assert_equal 0, McpRubyRun.count
  end

  test "captures stdout stderr and last expression inspect" do
    response = McpTools::RunRuby::Run.call(
      code: <<~RUBY,
        puts "hello-out"
        warn "hello-err"
        2 + 40
      RUBY
      server_context: @context
    )

    assert_not response.error?
    payload = JSON.parse(response.content.first[:text])
    assert_equal "ok", payload["status"]
    assert_includes payload["stdout"], "hello-out"
    assert_includes payload["stderr"], "hello-err"
    assert_equal "42", payload["result"]
    assert_match(/FULL PRODUCTION EVAL/i, payload["warning"])

    run = McpRubyRun.order(:id).last
    assert_equal @admin.id, run.user_id
    assert_equal "ok", run.status
    assert_includes run.code, "2 + 40"
    assert run.stdout_bytes.positive?
    assert run.stderr_bytes.positive?
    assert run.result_bytes.positive?
    assert run.output_digest.present?
  end

  test "returns tool error and audits ruby exceptions" do
    response = McpTools::RunRuby::Run.call(
      code: "raise 'boom-from-mcp'",
      server_context: @context
    )

    assert response.error?
    payload = JSON.parse(response.content.first[:text])
    assert_equal "error", payload["status"]
    assert_equal "RuntimeError", payload.dig("error", "class")
    assert_match(/boom-from-mcp/, payload.dig("error", "message"))

    run = McpRubyRun.order(:id).last
    assert_equal "error", run.status
    assert_equal "RuntimeError", run.error_class
    assert_match(/boom-from-mcp/, run.error_message)
  end

  test "times out long running code and audits timeout" do
    McpTools::RunRuby::Run.timeout_seconds = 0.05

    response = McpTools::RunRuby::Run.call(
      code: "sleep 2; 1",
      server_context: @context
    )

    assert response.error?
    payload = JSON.parse(response.content.first[:text])
    assert_equal "timeout", payload["status"]
    assert_equal "Timeout::Error", payload.dig("error", "class")

    run = McpRubyRun.order(:id).last
    assert_equal "timeout", run.status
    assert_equal "Timeout::Error", run.error_class
  end

  test "truncates oversized stdout" do
    McpTools::RunRuby::Run.max_output_bytes = 64

    response = McpTools::RunRuby::Run.call(
      code: "puts('x' * 200); :done",
      server_context: @context
    )

    assert_not response.error?
    payload = JSON.parse(response.content.first[:text])
    assert_equal "ok", payload["status"]
    assert payload.dig("truncated", "stdout")
    assert_includes payload["stdout"], "…(truncated)"
    assert_operator payload["stdout"].bytesize, :<, 200
  end

  test "audit rows are append-only" do
    McpTools::RunRuby::Run.call(code: "1", server_context: @context)
    run = McpRubyRun.order(:id).last

    assert_raises(ActiveRecord::ReadOnlyRecord) { run.update!(status: "error") }
  end

  private

  def issue_token_for(user)
    app = McpOauthApplication.register!(
      redirect_uris: [ "http://127.0.0.1/callback" ],
      client_name: "run_ruby test",
      token_endpoint_auth_method: "none"
    )
    issued = McpAccessToken.issue!(
      application: app,
      user:,
      scopes: McpAuth.scopes_supported,
      resource: McpAuth.resource_url
    )
    McpTokenVerifier.new.verify(issued[:access_token])
  end
end
