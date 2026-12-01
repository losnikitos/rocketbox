# frozen_string_literal: true

# Clarify GuideRule #11: "Look the part" → plain staff uniform/presentation copy.
class ClarifyGuideRule11UniformCopy < ActiveRecord::Migration[8.1]
  TITLE = "Wear a neat uniform"
  BODY = <<~MD.strip
    Everyone on the floor wears a neat black shirt and apron — no loud prints or weekend tees. Add a fresh neck strip under every cape; gloves for wet shaves. Clients notice how staff dress before they notice the fade.
  MD
  PROMPT = <<~P.strip
    Keep the same camera angle, composition, and scene as the source photo. Only change clothing and presentation: barber in a neat black shirt and clean white or black apron, fresh neck strip under the cape, tidy hair/beard. No loud prints or casual weekend tees. Leave background architecture, chairs, and lighting unchanged except for the outfit fix.
  P

  def up
    guide = Guide.find_by(slug: "barbershop") or return
    guide.rules.where(number: 11).update_all(title: TITLE, body: BODY, prompt: PROMPT)
  end

  def down
    guide = Guide.find_by(slug: "barbershop") or return
    guide.rules.where(number: 11).update_all(
      title: "Look the part",
      body: <<~MD.strip,
        The uniform is part of the brand. Black shirt, white apron on the floor — no loud prints or weekend tees while working.

        Add a fresh neck strip under every cape. For wet shaves, gloves on. Clients notice dress code before they notice the fade.
      MD
      prompt: PROMPT
    )
  end
end
