# frozen_string_literal: true

# One-off barbershop business audit sold as Product = audit (not a Studio Guide clone).
# Status machine: intake → awaiting_admin → generating → review → ready → unlocked.
class BusinessAudit < ApplicationRecord
  # v1 ships barbershops only; other Vertical::SLUGS stay reserved for later.
  VERTICAL_SLUGS = %w[barbershops].freeze

  STATUSES = %w[
    intake
    awaiting_admin
    generating
    review
    ready
    unlocked
  ].freeze

  OPEN_STATUSES = (STATUSES - %w[unlocked]).freeze

  belongs_to :user

  enum :status, STATUSES.index_by(&:itself), validate: true

  validates :vertical_slug, inclusion: { in: VERTICAL_SLUGS }
  validate :one_open_audit_per_user, if: :open?

  scope :open, -> { where(status: OPEN_STATUSES) }
  scope :for_vertical, ->(slug) { where(vertical_slug: slug.to_s) }

  def open? = OPEN_STATUSES.include?(status)

  def vertical = Vertical.find(vertical_slug)

  # Email + WhatsApp phone must both be on the user before leaving intake.
  def ready_to_submit?
    intake? && user&.email.present? && user.whatsapp_phone.present?
  end

  def submit!
    raise ArgumentError, "Audit is not ready to submit" unless ready_to_submit?

    update!(status: :awaiting_admin, submitted_at: Time.current)
    notify_admins!
  end

  # Admin gate into generation. Enqueues GenerateBusinessAuditJob (stub until M5).
  def inputs_ready!
    raise ArgumentError, "Audit is not awaiting admin review" unless awaiting_admin?

    update!(
      status: :generating,
      inputs_ready_at: Time.current,
      generating_started_at: Time.current
    )
    GenerateBusinessAuditJob.perform_later(id)
  end

  def self.ensure_for!(user, vertical_slug: "barbershops")
    user.open_business_audit || user.business_audits.create!(vertical_slug:)
  end

  # Shared web + WhatsApp converge: one open audit for audit-intent users, submit when email + WA phone are set.
  def self.sync_intake!(user, vertical_slug: "barbershops")
    return unless user&.audit?

    audit = ensure_for!(user, vertical_slug:)
    audit.submit! if audit.ready_to_submit?
    audit
  end

  def notify_admins!
    User.where(role: "admin").where.not(email: [ nil, "" ]).find_each do |admin|
      BusinessAuditMailer.with(audit: self, to: admin.email).submitted.deliver_later
    end
  end

  private

    def one_open_audit_per_user
      return if user_id.blank?

      scope = self.class.open.where(user_id:)
      scope = scope.where.not(id:) if persisted?
      return unless scope.exists?

      errors.add(:user, "already has an open business audit")
    end
end
