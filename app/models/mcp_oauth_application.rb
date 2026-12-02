# frozen_string_literal: true

class McpOauthApplication < ApplicationRecord
  has_many :mcp_authorization_codes, dependent: :destroy
  has_many :mcp_access_tokens, dependent: :destroy

  validates :client_id, presence: true, uniqueness: true
  validates :name, presence: true
  validate :redirect_uris_present

  def self.register!(redirect_uris:, name: nil, client_name: nil, token_endpoint_auth_method: "none")
    uris = Array(redirect_uris).map(&:presence).compact
    raise ArgumentError, "redirect_uris required" if uris.empty?

    confidential = token_endpoint_auth_method.to_s != "none"
    secret = confidential ? SecureRandom.urlsafe_base64(32) : nil

    create!(
      client_id: SecureRandom.urlsafe_base64(24),
      client_secret_digest: secret && McpAuth.digest(secret),
      name: (client_name.presence || name.presence || "MCP client"),
      redirect_uris: uris,
      confidential: confidential
    ).tap { |app| app.define_singleton_method(:issued_client_secret) { secret } }
  end

  def authenticate_secret(secret)
    return !confidential? if secret.blank?
    return false if client_secret_digest.blank?

    ActiveSupport::SecurityUtils.secure_compare(client_secret_digest, McpAuth.digest(secret))
  end

  def allows_redirect_uri?(uri)
    redirect_uris.include?(uri.to_s)
  end

  def as_registration_response
    {
      client_id: client_id,
      client_id_issued_at: created_at.to_i,
      redirect_uris: redirect_uris,
      token_endpoint_auth_method: confidential? ? "client_secret_post" : "none",
      grant_types: [ "authorization_code", "refresh_token" ],
      response_types: [ "code" ],
      client_name: name
    }.tap do |payload|
      payload[:client_secret] = issued_client_secret if respond_to?(:issued_client_secret) && issued_client_secret
    end
  end

  private

  def redirect_uris_present
    errors.add(:redirect_uris, "must include at least one URI") if Array(redirect_uris).compact_blank.empty?
  end
end
