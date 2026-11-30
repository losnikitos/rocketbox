# frozen_string_literal: true

class SeedBarbershopImportantCallout < ActiveRecord::Migration[8.1]
  def up
    chapter = Guide.find_by(slug: "barbershop")&.chapters&.order(:position)&.first
    return unless chapter
    return if chapter.callouts.exists?(kind: "important")

    chapter.callouts.create!(
      kind: "important",
      title: "Walk-ins judge the glass first",
      position: 0,
      body: <<~MD.strip
        Before anyone sits down, they read the facade. One clear name, clear glass, and a tidy door beat a wall of stickers every time.
      MD
    )
  end

  def down
    Guide.find_by(slug: "barbershop")&.chapters&.order(:position)&.first&.callouts&.where(kind: "important")&.destroy_all
  end
end
