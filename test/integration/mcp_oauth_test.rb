# frozen_string_literal: true

require "test_helper"

class McpOauthTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin_user)
    @app = McpOauthApplication.register!(
      redirect_uris: [ "http://127.0.0.1/callback" ],
      client_name: "Test Client",
      token_endpoint_auth_method: "none"
    )
    @verifier = "test-verifier-#{SecureRandom.hex(8)}"
    @challenge = Base64.urlsafe_encode64(Digest::SHA256.digest(@verifier), padding: false)
  end

  test "protected resource metadata is public" do
    get "/.well-known/oauth-protected-resource/mcp"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal McpAuth.resource_url, body["resource"]
    assert_includes body["authorization_servers"], McpAuth.issuer
  end

  test "authorization server metadata is public" do
    get "/.well-known/oauth-authorization-server"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal McpAuth.issuer, body["issuer"]
    assert_equal McpAuth.authorization_endpoint, body["authorization_endpoint"]
    assert_equal McpAuth.token_endpoint, body["token_endpoint"]
  end

  test "mcp requires bearer token" do
    post "/mcp",
      params: { jsonrpc: "2.0", method: "initialize", id: 1, params: { protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "test", version: "1" } } }.to_json,
      headers: mcp_headers
    assert_response :unauthorized
    assert_match(/Bearer/, response.headers["WWW-Authenticate"].to_s)
  end

  test "oauth code flow issues token usable on mcp tools" do
    sign_in_as(@admin)

    get oauth_authorize_path, params: authorize_params
    assert_response :success

    post oauth_authorize_path, params: authorize_params.merge(approve: "1")
    assert_response :redirect
    location = URI.parse(response.redirect_url)
    code = Rack::Utils.parse_query(location.query)["code"]
    assert code.present?

    post "/oauth/token", params: {
      grant_type: "authorization_code",
      code:,
      redirect_uri: "http://127.0.0.1/callback",
      client_id: @app.client_id,
      code_verifier: @verifier,
      resource: McpAuth.resource_url
    }
    assert_response :success
    tokens = JSON.parse(response.body)
    assert tokens["access_token"].present?

    post "/mcp",
      params: {
        jsonrpc: "2.0",
        method: "tools/call",
        id: 2,
        params: { name: "list_guides", arguments: {} }
      }.to_json,
      headers: mcp_headers.merge("Authorization" => "Bearer #{tokens["access_token"]}")
    assert_response :success
    assert_match(/barbershop|guides/i, response.body)
  end

  test "non-admin cannot authorize" do
    sign_in_as(users(:lazaro_nixon))
    get oauth_authorize_path, params: authorize_params
    assert_redirected_to root_path
  end

  private

  def authorize_params
    {
      client_id: @app.client_id,
      redirect_uri: "http://127.0.0.1/callback",
      response_type: "code",
      scope: McpAuth::SCOPE,
      state: "xyz",
      code_challenge: @challenge,
      code_challenge_method: "S256",
      resource: McpAuth.resource_url
    }
  end

  def mcp_headers
    {
      "CONTENT_TYPE" => "application/json",
      "Accept" => "application/json, text/event-stream",
      "Host" => "localhost"
    }
  end
end
