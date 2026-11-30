# frozen_string_literal: true

# Replace Visual appeal with Interior and exterior + Staff; move rules.
class SplitVisualAppealIntoInteriorAndStaff < ActiveRecord::Migration[8.1]
  STAFF_NUMBERS = [ 11, 24, 27 ].freeze

  # Street → signs → glass → interior surfaces → light → seating
  INTERIOR_ORDER = [
    10,  # Keep the facade clear
    14,  # Kill facade weeds monthly
    16,  # Keep the doorway clear
    34,  # No chairs on the pavement
    13,  # Remove peeling posters
    19,  # Use permanent signs only
    35,  # Use a modest sign — no lightbox
    18,  # Skip neon and cheap LEDs
    15,  # Post permanent business hours
    29,  # Put hours and logo on the window
    17,  # Put a promo sticker on the glass
    28,  # Clear visual clutter off the glass
    26,  # Use a neutral wall colour
    36,  # Tidy the ceiling
    25,  # Clear wires, speakers, and draped cloth
    12,  # Use warm light
    38,  # Use spot lights, not fill lights
    37,  # Clear things off the seats
    39   # Comfortable seating — not overstuffed
  ].freeze

  STAFF_ORDER = [
    11,  # Wear a neat uniform
    24,  # Wear a classic black apron
    27   # Closed shoes, black or neutral trousers
  ].freeze

  def up
    guide = Guide.find_by(slug: "barbershop") or return
    visual = guide.chapters.find_by(slug: "visual-appeal") or return

    guide.chapters.where("position >= 2").update_all("position = position + 1")

    staff = guide.chapters.create!(
      title: "Staff",
      slug: "staff",
      lede: "How the floor looks when someone is in the chair — uniform, apron, shoes.",
      position: 2
    )

    guide.rules.where(number: STAFF_NUMBERS).find_each do |rule|
      rule.update!(guide_chapter_id: staff.id, position: STAFF_ORDER.index(rule.number) + 1)
    end

    visual.update!(
      title: "Interior and exterior",
      slug: "interior-and-exterior",
      lede: "What walk-ins see from the street and inside — facade, signs, glass, light, walls, and seating."
    )

    INTERIOR_ORDER.each_with_index do |number, index|
      guide.rules.where(number:).update_all(position: index + 1, guide_chapter_id: visual.id)
    end
  end

  def down
    guide = Guide.find_by(slug: "barbershop") or return
    interior = guide.chapters.find_by(slug: "interior-and-exterior") or return
    staff = guide.chapters.find_by(slug: "staff")

    if staff
      staff.rules.find_each { |rule| rule.update!(guide_chapter_id: interior.id) }
      staff.destroy!
    end

    interior.update!(
      title: "Visual appeal",
      slug: "visual-appeal",
      lede: "What walk-ins see before they sit down — facade, uniform, and light."
    )

    guide.chapters.where("position >= 3").update_all("position = position - 1")

    # Restore previous Visual appeal listing order (by rule number, then insertion order).
    interior.rules.order(:number, :id).each.with_index(1) do |rule, position|
      rule.update_columns(position:)
    end
  end
end
