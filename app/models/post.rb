# frozen_string_literal: true

# Studio promo video config: references a coded Preset, holds source image + rules.
# Gaps between shots use an uploaded PostTransition video when attached, else xfade.
# Previewed scene-by-scene in Studio; rendered to MP4 via PostRender.
class Post < ApplicationRecord
  has_many :renders, class_name: "PostRender", dependent: :destroy, inverse_of: :post
  has_many :frames, -> { order(:position) }, class_name: "PostFrame", dependent: :destroy, inverse_of: :post
  has_many :transitions, -> { order(:position) }, class_name: "PostTransition", dependent: :destroy, inverse_of: :post

  validates :preset_slug, presence: true
  validates :vertical_slug, inclusion: { in: Vertical::SLUGS }
  validate :preset_exists

  scope :for_vertical, ->(slug) { where(vertical_slug: slug.to_s) }

  after_update :wipe_frames_for_new_source!, if: :saved_change_to_source?
  after_update :sync_frames_to_rules!, if: :saved_change_to_rules?
  after_update :invalidate_renders!, if: -> { saved_change_to_source? || saved_change_to_rules? }

  def vertical = Vertical.find(vertical_slug)

  def preset = Preset.find(preset_slug)

  def scenes = preset.scenes_for(self)

  def find_scene(slug) = preset.find_scene(slug, post: self)

  def rules_list = Array(rules).map(&:to_i)

  def frame_at(position) = frames.find_by(position:)

  def transition_at(position) = transitions.find_by(position:)

  # Ensures a PostTransition row for the given scene index (for upload UI).
  def transition_for!(position)
    transitions.find_or_create_by!(position: position.to_i)
  end

  # Studio Media bank item chosen as v0 (`posts.source` stores its id).
  def source_media
    id = source.to_s.presence or return
    LibraryMedia.bank_for(vertical_slug).find_by(id:)
  end

  def invalidate_renders!
    renders.destroy_all
  end

  def self.ensure_defaults!(vertical_slug = Vertical::DEFAULT_SLUG)
    Preset.all.each do |preset|
      for_vertical(vertical_slug).find_by(preset_slug: preset.slug) ||
        create!(preset.default_post_attrs.merge(vertical_slug: vertical_slug.to_s))
    end
  end

  private

    def preset_exists
      Preset.find(preset_slug)
    rescue ActiveRecord::RecordNotFound
      errors.add(:preset_slug, "is not a known preset")
    end

    # Source change invalidates every generated still.
    def wipe_frames_for_new_source!
      frames.destroy_all
    end

    # Rules edits keep frames whose rule_number is still selected, re-index positions,
    # and drop only frames (and orphan transition slots) for removed rules.
    def sync_frames_to_rules!
      list = rules_list
      available = frames.order(:position).to_a
      keep = []

      list.each_with_index do |rule_number, i|
        idx = available.index { |f| f.rule_number == rule_number }
        next unless idx

        keep << [ available.delete_at(idx), i + 1 ]
      end

      transaction do
        available.each(&:destroy!)
        # Park then re-index so unique (post_id, position) never clashes mid-reorder.
        keep.each_with_index { |(frame, _), i| frame.update_columns(position: -(i + 1)) }
        keep.each { |frame, position| frame.update!(position:) }
        transitions.where("position >= ?", list.size).find_each(&:destroy!)
      end
    end
end
