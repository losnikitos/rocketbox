# frozen_string_literal: true

# First-party OAuth authorization server for the Studio MCP endpoint at /mcp.
# Issues opaque tokens; the MCP transport verifies them via McpTokenVerifier.
module McpAuth
  SCOPE = "mcp:studio"
  CODE_TTL = 10.minutes
  ACCESS_TTL = 1.hour
  REFRESH_TTL = 30.days

  module_function

  def base_url
    if ENV["MCP_BASE_URL"].present?
      ENV["MCP_BASE_URL"].to_s.chomp("/")
    elsif Rails.env.production?
      "https://rocketbox.plus"
    elsif Rails.env.test?
      "http://localhost"
    else
      "http://localhost:3003"
    end
  end

  def issuer = base_url
  def resource_url = "#{base_url}/mcp"
  def authorization_endpoint = "#{base_url}/oauth/authorize"
  def token_endpoint = "#{base_url}/oauth/token"
  def registration_endpoint = "#{base_url}/oauth/register"
  def scopes_supported = [ SCOPE ]

  def resource_metadata
    @resource_metadata ||= MCP::Server::OAuth::ProtectedResourceMetadata.new(
      resource: resource_url,
      authorization_servers: [ issuer ],
      scopes_supported: scopes_supported,
      resource_name: "Rocketbox Studio"
    )
  end

  def authorization_server_metadata
    {
      issuer: issuer,
      authorization_endpoint: authorization_endpoint,
      token_endpoint: token_endpoint,
      registration_endpoint: registration_endpoint,
      response_types_supported: [ "code" ],
      grant_types_supported: [ "authorization_code", "refresh_token" ],
      code_challenge_methods_supported: [ "S256" ],
      token_endpoint_auth_methods_supported: [ "none", "client_secret_post", "client_secret_basic" ],
      scopes_supported: scopes_supported,
      resource_indicators_supported: true
    }
  end

  def digest(value) = Digest::SHA256.hexdigest(value.to_s)

  def normalize_scopes(value)
    list = Array(value).flat_map { it.to_s.split }.map(&:presence).compact.uniq
    list = scopes_supported if list.empty?
    unknown = list - scopes_supported
    raise ArgumentError, "Unsupported scopes: #{unknown.join(", ")}" if unknown.any?

    list
  end

  def pkce_challenge_valid?(verifier:, challenge:, method: "S256")
    return false if verifier.blank? || challenge.blank?
    return false unless method == "S256"

    digest = Base64.urlsafe_encode64(Digest::SHA256.digest(verifier), padding: false)
    ActiveSupport::SecurityUtils.secure_compare(digest, challenge)
  end
end
