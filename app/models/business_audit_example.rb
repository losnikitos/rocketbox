# frozen_string_literal: true

# Before/after pair for a selected audit rule. Before points at LibraryMedia (user or bank);
# after is generated async via RubyLLM.paint (same-scene transform).
class BusinessAuditExample < ApplicationRecord
  belongs_to :business_audit_rule, inverse_of: :examples
  belongs_to :before_media, class_name: "LibraryMedia", optional: true

  has_one_attached :after_image do |image|
    image.variant :thumb, resize_to_limit: [ 720, 720 ]
  end

  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :visible, -> { where(hidden: false) }
  scope :ordered, -> { order(:position, :id) }

  delegate :business_audit, :guide_rule, to: :business_audit_rule

  def before_ready? = before_media&.file&.attached?
  def after_ready? = after_image.attached?
  def after_failed? = after_error.present?
end
