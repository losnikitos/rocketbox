# frozen_string_literal: true

# Guide promo: before → (overlay → frame)×n → CTA. Settings: source, rules.
# Overlay copy comes from the guide's rules; CTA is hard-coded here.
# Stickers (ActiveAdmin PostSticker): confused 0.5s → idea+card 2s; character on CTA.
# Tune motion at /internal/presets/guide-promo?vertical= (localStorage authoring UI → JSON handoff).
class Preset::GuidePromo < Preset
  SLUG = "guide-promo"
  NAME = "Guide promo"
  GUIDE_SLUG = "barbershop"
  CTA_TEXT = "Comment “GUIDE” to get the full guide to opening your barbershop"
  CTA_HREF = "/barbershops/guides/barbershop"

  # GSAP overlay params (Studio authoring + Ferrum MP4 scrub).
  # Studio timeline UI exports this shape for agents to hardcode later.
  ANIMATION = {
    "preset" => SLUG,
    "version" => 2,
    "easing" => "linear",
    "confused_s" => 0.5,
    "card_s" => 2.0,
    "still_hold_s" => 2.0,
    "confused" => {
      "fly_in_s" => 0.15,
      "fly_out_s" => 0.15,
      "from_y_pct" => 120,
      "bottom_cqi" => 6,
      "right_cqi" => 4,
      "width_pct" => 42
    },
    "idea" => {
      "fly_in_s" => 0.175,
      "fly_out_s" => 0.15,
      "from_y_pct" => 120,
      "bottom_cqi" => 6,
      "right_cqi" => 4,
      "width_pct" => 42,
      "overlap_s" => 0.025
    },
    "card" => {
      "rotate_deg" => 5,
      "fly_in_s" => 0.175,
      "fly_out_s" => 0.15,
      "from_y_pct" => 120
    },
    "character" => {
      "bottom_cqi" => 2,
      "left_cqi" => 2,
      "width_pct" => 46,
      "rotate_deg" => -3
    }
  }.freeze

  CONFUSED_S = ANIMATION["confused_s"]
  CARD_S = ANIMATION["card_s"]

  def slug = SLUG
  def name = NAME
  def guide_slug = GUIDE_SLUG
  def cta_text = CTA_TEXT
  def cta_href = CTA_HREF
  def overlay_duration = CONFUSED_S + CARD_S
  def animation = ANIMATION
  def animation_json = JSON.pretty_generate(ANIMATION)
  def guide = Guide.find_by!(slug: guide_slug)

  def overlays
    guide.rules.map { Overlay.new(number: it.number, text: it.title) }
  end

  def default_post_attrs
    {
      preset_slug: slug,
      source: "",
      rules: []
    }
  end

  # Scenes for a Post: source → (overlay → transition → frame)* → CTA.
  # Missing/unattached frames stay in the strip as empty (gray) stills.
  # Transition `video` is the optional PostTransition for that gap.
  def scenes_for(post)
    rules = Array(post.rules).map(&:to_i)
    scenes = []
    current = post.source_media

    scenes << Scene.new(slug: "v0", kind: :still, label: "v0 — source",
      image: current, from: nil, to: nil, text: nil, href: nil, video: nil)

    rules.each_with_index do |number, i|
      text = overlay_text(number).presence || "Rule ##{number}"
      scenes << Scene.new(slug: "overlay-#{number}", kind: :overlay, label: "Overlay · rule ##{number}",
        image: current, from: nil, to: nil, text: "Rule ##{number}\n#{text}", href: nil, video: nil)

      frame = post.frame_at(i + 1)
      next_ref = frame&.file&.attached? ? frame : nil

      scenes << Scene.new(slug: "transition-#{i}", kind: :transition, label: "Transition → v#{i + 1}",
        image: nil, from: current, to: next_ref, text: nil, href: nil, video: post.transition_at(i))
      current = next_ref
      scenes << Scene.new(slug: "v#{i + 1}", kind: :still, label: "v#{i + 1}",
        image: current, from: nil, to: nil, text: nil, href: nil, video: nil)
    end

    scenes << Scene.new(slug: "cta", kind: :cta, label: "CTA — guide",
      image: current, from: nil, to: nil, text: cta_text, href: cta_href, video: nil)
    scenes
  end
end
