# frozen_string_literal: true

module McpTools
  class Base < MCP::Tool
    class << self
      def require_admin!(server_context)
        auth = server_context&.auth_info
        raise ArgumentError, "Unauthorized" unless auth

        user = User.find_by(id: auth.subject)
        raise ArgumentError, "Unauthorized" unless user&.admin?

        user
      end

      def json(data)
        MCP::Tool::Response.new([ { type: "text", text: JSON.pretty_generate(data) } ])
      end

      def tool_error(message)
        MCP::Tool::Response.new([ { type: "text", text: JSON.pretty_generate(error: message) } ], error: true)
      end

      def with_admin(server_context)
        user = require_admin!(server_context)
        yield user
      rescue ActiveRecord::RecordNotFound
        tool_error("Not found")
      rescue ArgumentError, ActiveRecord::RecordInvalid => e
        tool_error(e.message)
      end

      # Session vertical (User#studio_vertical_slug via set_vertical), optional per-call override.
      def resolve_vertical!(user, vertical_slug = nil)
        slug = vertical_slug.presence || user.studio_vertical_slug.presence
        raise ArgumentError, "No vertical set. Call set_vertical with slug barbershops or language-schools (or pass vertical=)." if slug.blank?

        Vertical.find(slug)
      end

      def vertical_property
        { type: "string", description: "Optional vertical slug override; defaults to session vertical from set_vertical" }
      end

      # Internal HTML URL: /internal/...path?vertical=slug (& optional extra query).
      def studio_url(*parts, vertical:, format: nil, **query)
        path = [ "/internal", *parts.map(&:to_s) ].join("/")
        path = "#{path}.#{format}" if format
        q = { vertical: vertical.to_s }.merge(query)
        "#{McpAuth.base_url}#{path}?#{Rack::Utils.build_query(q)}"
      end

      def blob_url(attachment)
        return unless attachment&.attached?

        uri = URI.parse(McpAuth.base_url)
        Rails.application.routes.url_helpers.rails_blob_url(
          attachment,
          host: uri.host,
          port: uri.port,
          protocol: uri.scheme
        )
      end

      def attach_image!(record, name, source)
        return if source.blank?

        io, filename, content_type = decode_source(source, label: "Image")
        record.public_send(name).attach(io:, filename:, content_type:)
      end

      def attach_pdf!(record, source, filename: nil)
        io, decoded_name, = decode_source(source, label: "PDF")
        bytes = io.read
        raise ArgumentError, "PDF is empty" if bytes.blank?
        raise ArgumentError, "PDF must be 15 MB or smaller" if bytes.bytesize > GuideRule::PDF_MAX_BYTES
        raise ArgumentError, "PDF source must be a PDF" unless bytes.start_with?("%PDF-")

        name = filename.to_s.strip.presence || decoded_name.presence || "checklist.pdf"
        name = File.basename(name)
        name = "checklist.pdf" if name.blank? || name == "."
        name = "#{name}.pdf" unless name.downcase.end_with?(".pdf")
        record.pdf.attach(io: StringIO.new(bytes), filename: name, content_type: "application/pdf")
      rescue RemoteFile::Error => e
        raise ArgumentError, e.message
      end

      def decode_source(source, label:)
        source = source.to_s
        if source.start_with?("data:")
          header, data = source.split(",", 2)
          raise ArgumentError, "Invalid data URI" if data.blank?

          content_type = header[/\Adata:([^;]+)/, 1].presence || "application/octet-stream"
          ext = content_type.split("/").last.to_s.tr("+", ".").presence || "bin"
          ext = "jpg" if ext == "jpeg"
          [ StringIO.new(Base64.decode64(data)), "upload.#{ext}", content_type ]
        elsif source.start_with?("http://", "https://")
          io = RemoteFile.fetch(source)
          [ io, RemoteFile.filename(source), io.content_type.presence || "application/octet-stream" ]
        else
          raise ArgumentError, "#{label} source must be an https URL or data URI"
        end
      end
    end
  end
end
