# frozen_string_literal: true

# Uploaded video used as the transition between two Studio Post shots.
# `position` matches the transition scene index (`transition-0`, `transition-1`, …).
# When no video is attached, the render path falls back to xfade.
class PostTransition < ApplicationRecord
  belongs_to :post, inverse_of: :transitions
  has_one_attached :video

  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 },
    uniqueness: { scope: :post_id }

  def video? = video.attached?
end
