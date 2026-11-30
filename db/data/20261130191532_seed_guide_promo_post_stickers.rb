# frozen_string_literal: true

class SeedGuidePromoPostStickers < ActiveRecord::Migration[8.1]
  SEEDS = [
    { slug: "confused", name: "Confused", position: 1, filename: "confused.png" },
    { slug: "idea", name: "Has an idea", position: 2, filename: "idea.png" },
    { slug: "character", name: "Barber tips character", position: 3, filename: "character.png" }
  ].freeze

  def up
    SEEDS.each do |attrs|
      PostSticker.ensure_seeded!(preset_slug: Preset::GuidePromo::SLUG, **attrs)
    end
  end

  def down
    PostSticker.where(preset_slug: Preset::GuidePromo::SLUG, slug: SEEDS.map { it[:slug] }).find_each(&:destroy!)
  end
end
