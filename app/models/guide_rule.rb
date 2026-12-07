# frozen_string_literal: true

class GuideRule < ApplicationRecord
  DIMENSION_RANGE = 1..3
  DIMENSION_ATTRIBUTES = %i[priority money_cost time_cost].freeze

  extend FriendlyId
  include GuideSearchable

  # One downloadable checklist (or similar) per rule. Before/after pairs stay on examples.
  PDF_MAX_BYTES = 15.megabytes

  belongs_to :guide, inverse_of: :rules
  belongs_to :chapter, class_name: "GuideChapter", foreign_key: :guide_chapter_id, inverse_of: :rules
  has_many :examples, -> { ordered }, class_name: "GuideRuleExample", dependent: :destroy, inverse_of: :guide_rule
  has_one_attached :pdf

  # Not a column. ActiveAdmin sets it to drop the checklist without uploading a replacement.
  attribute :remove_pdf, :boolean, default: false

  # Scoped to the guide; history keeps old slugs working after renames (same idea as Workflow).
  friendly_id :title, use: %i[slugged finders history scoped], scope: :guide

  validates :title, :number, :position, presence: true
  validates :number, uniqueness: { scope: :guide_id }
  validates :priority, :money_cost, :time_cost,
    inclusion: { in: DIMENSION_RANGE }, allow_nil: true
  validate :rule_links_must_resolve
  validate :pdf_must_be_a_pdf, if: -> { attachment_changes.key?("pdf") }

  before_validation :assign_guide_from_chapter, on: :create
  after_save :purge_pdf_when_removed

  def label = "Rule ##{number}"
  def fragment = "rule-#{friendly_id.presence || number}"
  def number_fragment = "rule-#{number}"

  def dimensions?
    DIMENSION_ATTRIBUTES.any? { |attr| public_send(attr).present? }
  end

  def cost_or_time?
    money_cost.present? || time_cost.present?
  end

  # Eager-load what the public rule section renders: the checklist PDF and example images.
  def self.content_includes
    {
      pdf_attachment: :blob,
      examples: { before_image_attachment: :blob, after_image_attachment: :blob }
    }
  end

  # A numeric slug would collide with number-based rule: targets and old #rule-N anchors.
  def normalize_friendly_id(text) = super.then { it.match?(/\A\d+\z/) ? "rule-#{it}" : it }

  def should_generate_new_friendly_id? = title_changed? || super

  private

  def assign_guide_from_chapter
    self.guide_id ||= chapter&.guide_id
  end

  def rule_links_must_resolve
    return if body.blank? || guide.nil?

    GuideRuleLinks.unresolved_targets(body, guide: guide).each do |target|
      errors.add(:body, "references unknown rule:#{target}")
    end
  end

  def guide_search_embed_attributes = %i[title body number guide_chapter_id]

  def pdf_must_be_a_pdf
    blob = attachment_changes["pdf"]&.blob
    return if blob.nil?

    if blob.byte_size.to_i > PDF_MAX_BYTES
      errors.add(:pdf, "must be 15 MB or smaller")
    elsif blob.content_type != "application/pdf"
      errors.add(:pdf, "must be a PDF")
    end
  end

  def purge_pdf_when_removed
    return unless remove_pdf
    return if attachment_changes.key?("pdf")

    pdf.purge if pdf.attached?
  end
end
