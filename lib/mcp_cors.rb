# frozen_string_literal: true

# Minimal CORS for /mcp and OAuth discovery/token endpoints (browser MCP Inspector).
class McpCors
  PATHS = %r{\A/(mcp|oauth/|\.well-known/)}

  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) unless env["PATH_INFO"].to_s.match?(PATHS)

    if env["REQUEST_METHOD"] == "OPTIONS"
      return [ 204, cors_headers(env), [] ]
    end

    status, headers, body = @app.call(env)
    [ status, headers.merge(cors_headers(env)), body ]
  end

  private

  def cors_headers(env)
    origin = env["HTTP_ORIGIN"].presence || "*"
    {
      "Access-Control-Allow-Origin" => origin,
      "Access-Control-Allow-Methods" => "GET, POST, DELETE, OPTIONS",
      "Access-Control-Allow-Headers" => "Authorization, Content-Type, Accept, Mcp-Session-Id, MCP-Protocol-Version",
      "Access-Control-Expose-Headers" => "Mcp-Session-Id, WWW-Authenticate",
      "Access-Control-Max-Age" => "86400",
      "Vary" => "Origin"
    }
  end
end
