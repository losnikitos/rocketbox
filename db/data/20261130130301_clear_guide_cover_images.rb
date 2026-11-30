# frozen_string_literal: true

class ClearGuideCoverImages < ActiveRecord::Migration[8.1]
  def up
    Guide.where.not(cover_image: [ nil, "" ]).update_all(cover_image: nil)
  end

  def down
    Guide.find_by(slug: "barbershop")&.update!(cover_image: "/guides/barbershop/clean.jpg")
  end
end
