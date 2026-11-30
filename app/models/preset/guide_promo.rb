# frozen_string_literal: true

# Guide promo: before → (overlay → frame)×n → CTA. Settings: source, rules.
# Overlay copy comes from the guide's rules; CTA is hard-coded here.
# Stickers (ActiveAdmin PostSticker): confused 0.5s → idea+card 2s; character on CTA.
class Preset::GuidePromo < Preset
  SLUG = "guide-promo"
  NAME = "Guide promo"
  GUIDE_SLUG = "barbershop"
  CTA_TEXT = "Comment “GUIDE” to get the full guide to opening your barbershop"
  CTA_HREF = "/guides/barbershop"
  CONFUSED_S = 0.5
  CARD_S = 2.0

  def slug = SLUG
  def name = NAME
  def guide_slug = GUIDE_SLUG
  def cta_text = CTA_TEXT
  def cta_href = CTA_HREF
  def overlay_duration = CONFUSED_S + CARD_S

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
