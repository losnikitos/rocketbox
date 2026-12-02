# frozen_string_literal: true

require "mcp_cors"
require "mcp_auth"
require "mcp_token_verifier"

# RFC 9728 Protected Resource Metadata for /mcp (must sit above the bearer-protected transport).
Rails.application.config.middleware.use(
  MCP::Server::OAuth::ProtectedResourceMetadataMiddleware,
  McpAuth.resource_metadata
)

Rails.application.config.middleware.insert_before(0, McpCors)
