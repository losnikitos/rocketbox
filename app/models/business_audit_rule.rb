# frozen_string_literal: true

# A canon GuideRule selected for one BusinessAudit (about one per chapter).
class BusinessAuditRule < ApplicationRecord
  belongs_to :business_audit
  belongs_to :guide_rule
  has_many :examples, -> { order(:position, :id) },
    class_name: "BusinessAuditExample",
    dependent: :destroy,
    inverse_of: :business_audit_rule

  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :guide_rule_id, uniqueness: { scope: :business_audit_id }

  scope :visible, -> { where(hidden: false) }
  scope :ordered, -> { order(:position, :id) }

  delegate :title, :body, :number, :prompt, :chapter, to: :guide_rule

  def before_ready?
    examples.any? { |example| example.before_media&.file&.attached? }
  end
end
