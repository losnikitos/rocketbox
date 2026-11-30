# frozen_string_literal: true

# A chapter callout interleaved with rules (shared position sequence on the chapter).
# kind `important` shows the Barber Tips character sticker beside the copy.
class GuideCallout < ApplicationRecord
  KINDS = %w[important].freeze

  belongs_to :chapter, class_name: "GuideChapter", foreign_key: :guide_chapter_id, inverse_of: :callouts

  validates :kind, inclusion: { in: KINDS }
  validates :body, :position, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def important? = kind == "important"
  def fragment = "callout-#{id}"
  def label = title.presence || kind.to_s.humanize
end
