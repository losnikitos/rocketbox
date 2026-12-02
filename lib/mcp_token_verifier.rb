# frozen_string_literal: true

# Opaque-token verifier for the Studio MCP resource server.
class McpTokenVerifier < MCP::Server::OAuth::TokenVerifier
  def verify(token)
    record = McpAccessToken.authenticate(token)
    raise MCP::Server::OAuth::InvalidTokenError, "The access token is invalid" unless record
    raise MCP::Server::OAuth::InvalidTokenError, "The access token audience is invalid" unless record.resource == McpAuth.resource_url
    raise MCP::Server::OAuth::InvalidTokenError, "The access token subject is not an admin" unless record.user&.admin?

    MCP::Server::OAuth::AccessToken.new(
      token: token,
      client_id: record.mcp_oauth_application.client_id,
      scopes: record.scope_list,
      expires_at: record.expires_at.to_i,
      subject: record.user_id.to_s,
      issuer: McpAuth.issuer,
      audience: record.resource,
      resource: record.resource,
      claims: {
        "sub" => record.user_id.to_s,
        "client_id" => record.mcp_oauth_application.client_id,
        "scope" => record.scopes,
        "aud" => record.resource,
        "iss" => McpAuth.issuer,
        "exp" => record.expires_at.to_i
      }
    )
  end
end
