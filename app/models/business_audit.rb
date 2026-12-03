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

  private

    def one_open_audit_per_user
      return if user_id.blank?

      scope = self.class.open.where(user_id:)
      scope = scope.where.not(id:) if persisted?
      return unless scope.exists?

      errors.add(:user, "already has an open business audit")
    end
end
