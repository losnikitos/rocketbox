# frozen_string_literal: true

# A before/after (or don't/do) pair for a GuideRule. Presentation is up to the view —
# side-by-side today; a movable split can reuse the same attachments and captions later.
# `frame` picks chrome: photo (default crop) or phone (bezel via shared/iphone_shell).
# `kind` is image (Active Storage before/after) or html (ERB Instagram mocks under
# guides/instagram/examples/#{template}_before|_after).
class GuideRuleExample < ApplicationRecord
  FRAMES = %w[photo phone].freeze
  KINDS = %w[image html].freeze
  # Template keys for html examples — each needs _#{key}_before and _#{key}_after partials.
  TEMPLATES = %w[r100 r101 r102 r103 r105 r106 r107 r108 r109 r110].freeze

  belongs_to :guide_rule, inverse_of: :examples

  has_one_attached :before_image do |image|
    image.variant :thumb, resize_to_limit: [ 720, 720 ]
  end
  has_one_attached :after_image do |image|
    image.variant :thumb, resize_to_limit: [ 720, 720 ]
  end

  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :frame, inclusion: { in: FRAMES }
  validates :kind, inclusion: { in: KINDS }
  validates :template, inclusion: { in: TEMPLATES }, allow_nil: true
  validates :template, presence: true, if: :html?
  validates :before_image, :after_image, presence: true, if: :image?

  before_validation :assign_position, on: :create
  before_validation :normalize_html_defaults

  scope :ordered, -> { order(:position, :id) }

  def before_label = before_description.presence || "Before"
  def after_label = after_description.presence || "After"
  def phone_frame? = frame == "phone" || html?
  def image? = kind == "image"
  def html? = kind == "html"

  def before_partial = "guides/instagram/examples/#{template}_before"
  def after_partial = "guides/instagram/examples/#{template}_after"

  def fragment = "example-#{id}"
  def before_fragment = "#{fragment}-before"
  def after_fragment = "#{fragment}-after"

  private

  def assign_position
    return if position.present? && position != 0
    return unless guide_rule

    self.position = (guide_rule.examples.maximum(:position) || 0) + 1
  end

  def normalize_html_defaults
    return unless html?

    self.frame = "phone"
    self.template = template.to_s.presence
  end
end
