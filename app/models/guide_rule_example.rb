# frozen_string_literal: true

# A before/after (or don't/do) image pair for a GuideRule. Presentation is up to the view —
# side-by-side today; a movable split can reuse the same attachments and captions later.
# `frame` picks chrome: photo (default crop) or phone (bezel via shared/iphone_shell).
class GuideRuleExample < ApplicationRecord
  FRAMES = %w[photo phone].freeze

  belongs_to :guide_rule, inverse_of: :examples

  has_one_attached :before_image do |image|
    image.variant :thumb, resize_to_limit: [ 720, 720 ]
  end
  has_one_attached :after_image do |image|
    image.variant :thumb, resize_to_limit: [ 720, 720 ]
  end

  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :frame, inclusion: { in: FRAMES }
  validates :before_image, :after_image, presence: true

  before_validation :assign_position, on: :create

  scope :ordered, -> { order(:position, :id) }

  def before_label = before_description.presence || "Before"
  def after_label = after_description.presence || "After"
  def phone_frame? = frame == "phone"

  def fragment = "example-#{id}"
  def before_fragment = "#{fragment}-before"
  def after_fragment = "#{fragment}-after"

  private

  def assign_position
    return if position.present? && position != 0
    return unless guide_rule

    self.position = (guide_rule.examples.maximum(:position) || 0) + 1
  end
end
