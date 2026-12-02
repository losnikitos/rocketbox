# frozen_string_literal: true

class McpAccessToken < ApplicationRecord
  belongs_to :mcp_oauth_application
  belongs_to :user

  scope :active, -> { where(revoked_at: nil).where("expires_at > ?", Time.current) }

  def self.issue!(application:, user:, scopes:, resource:)
    access = SecureRandom.urlsafe_base64(32)
    refresh = SecureRandom.urlsafe_base64(32)
    create!(
      mcp_oauth_application: application,
      user:,
      token_digest: McpAuth.digest(access),
      refresh_token_digest: McpAuth.digest(refresh),
      scopes: Array(scopes).join(" "),
      resource:,
      expires_at: McpAuth::ACCESS_TTL.from_now
    )
    { access_token: access, refresh_token: refresh, expires_in: McpAuth::ACCESS_TTL.to_i, scope: Array(scopes).join(" ") }
  end

  def self.authenticate(raw)
    active.find_by(token_digest: McpAuth.digest(raw))
  end

  def self.refresh!(raw_refresh, application:)
    record = where(revoked_at: nil, mcp_oauth_application: application)
      .find_by(refresh_token_digest: McpAuth.digest(raw_refresh))
    return unless record
    return if record.created_at < McpAuth::REFRESH_TTL.ago

    record.update!(revoked_at: Time.current)
    issue!(
      application: record.mcp_oauth_application,
      user: record.user,
      scopes: record.scope_list,
      resource: record.resource
    )
  end

  def scope_list = scopes.to_s.split
end
