# frozen_string_literal: true

# PNG sticker overlay for a Studio Post preset (e.g. guide-promo confused / idea / character).
# Managed in ActiveAdmin; seeded from db/seed_assets/post_stickers.
class PostSticker < ApplicationRecord
  has_one_attached :image

  validates :preset_slug, :slug, :name, presence: true
  validates :slug, uniqueness: { scope: :preset_slug }, format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }
  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :image, presence: true
  validate :preset_exists

  scope :for_preset, ->(slug) { where(preset_slug: slug).order(:position, :id) }

  def self.seed_asset_path(filename) = Rails.root.join("db/seed_assets/post_stickers", filename)

  # Shared barber-tips character (guide-promo seed); used on Post CTA and guide covers/callouts.
  def self.character = find_by(preset_slug: Preset::GuidePromo::SLUG, slug: "character")

  def self.ensure_seeded!(preset_slug:, slug:, name:, position:, filename:)
    path = seed_asset_path(filename)
    raise Errno::ENOENT, path.to_s unless path.file?

    sticker = find_or_initialize_by(preset_slug:, slug:)
    sticker.assign_attributes(name:, position:)
    unless sticker.image.attached?
      sticker.image.attach(io: path.open, filename:, content_type: "image/png")
    end
    sticker.save!
    sticker
  end

  private

    def preset_exists
      Preset.find(preset_slug)
    rescue ActiveRecord::RecordNotFound
      errors.add(:preset_slug, "is not a known preset")
    end
end
