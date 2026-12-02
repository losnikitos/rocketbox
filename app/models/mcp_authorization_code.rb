# frozen_string_literal: true

class McpAuthorizationCode < ApplicationRecord
  belongs_to :mcp_oauth_application
  belongs_to :user

  scope :active, -> { where(revoked_at: nil).where("expires_at > ?", Time.current) }

  def self.issue!(application:, user:, redirect_uri:, code_challenge:, code_challenge_method:, scopes:, resource:)
    raw = SecureRandom.urlsafe_base64(32)
    create!(
      mcp_oauth_application: application,
      user:,
      code_digest: McpAuth.digest(raw),
      redirect_uri:,
      code_challenge:,
      code_challenge_method:,
      scopes: Array(scopes).join(" "),
      resource:,
      expires_at: McpAuth::CODE_TTL.from_now
    )
    raw
  end

  def self.consume!(raw)
    record = active.find_by(code_digest: McpAuth.digest(raw))
    return unless record

    record.update!(revoked_at: Time.current)
    record
  end

  def scope_list = scopes.to_s.split
end
