# frozen_string_literal: true

class GuideRule < ApplicationRecord
  DIMENSION_RANGE = 1..3
  DIMENSION_ATTRIBUTES = %i[priority money_cost time_cost].freeze

  include GuideSearchable

  belongs_to :guide, inverse_of: :rules
  belongs_to :chapter, class_name: "GuideChapter", foreign_key: :guide_chapter_id, inverse_of: :rules
  has_many :examples, -> { ordered }, class_name: "GuideRuleExample", dependent: :destroy, inverse_of: :guide_rule

  validates :title, :number, :position, presence: true
  validates :number, uniqueness: { scope: :guide_id }
  validates :priority, :money_cost, :time_cost,
    inclusion: { in: DIMENSION_RANGE }, allow_nil: true

  before_validation :assign_guide_from_chapter, on: :create

  def label = "Rule ##{number}"
  def fragment = "rule-#{number}"

  def dimensions?
    DIMENSION_ATTRIBUTES.any? { |attr| public_send(attr).present? }
  end

  private

  def assign_guide_from_chapter
    self.guide_id ||= chapter&.guide_id
  end

  def guide_search_embed_attributes = %i[title body number guide_chapter_id]
end
