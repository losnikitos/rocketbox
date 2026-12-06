# frozen_string_literal: true

# Guide promo: before → (overlay → frame)×n → CTA. Settings: source, rules.
# Overlay copy comes from the guide's rules; CTA is hard-coded here.
# Stickers (ActiveAdmin PostSticker): confused flies in over the still before each overlay → the overlay opens with
# an in-place crossfade to idea + rule card; character on CTA.
# Motion + scene durations live in ANIMATION; scrub on a post’s Preview tab.
class Preset::GuidePromo < Preset
  SLUG = "guide-promo"
  NAME = "Guide promo"
  GUIDE_SLUG = "barbershop"
  CTA_TEXT = "Comment “GUIDE” to get the full guide to opening your barbershop"
  CTA_HREF = "/barbershops/guides/barbershop"
  OVERLAY_TIMELINE_JS = Rails.root.join("app/javascript/guide_promo/overlay_timeline.js")

  # Sole param blob for GSAP overlay motion + Preview/MP4 scene holds.
  # Confused and idea share one slot (confused placement); idea + card appear opacity-only.
  # Star burst Lottie plays when idea appears (scrubbed with the timeline).
  STAR_BURST_JS = Rails.root.join("app/javascript/guide_promo/star_burst_data.js")
  LOTTIE_UMD_JS = Rails.root.join("vendor/javascript/lottie_light.umd.min.js")

  ANIMATION = {
    "preset" => SLUG,
    "version" => 7,
    "easing" => "linear",
    "confused_s" => 0.5, # confused is on screen this long at the end of the still before an overlay
    "card_s" => 2.0, # overlay length: confused crossfades to idea + card at its start
    "still_hold_s" => 1.0,
    "cta_hold_s" => 2.0,
    "transition_fade_s" => 0.5,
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
      # Lottie is ~1s @ 30fps (1125×207 strip); width relative to the overlay stage.
      "burst_s" => 1.0,
      "burst_width_pct" => 95,
      "burst_bottom_cqi" => 18,
      "burst_right_cqi" => -8
    },
    "card" => {
      "rotate_deg" => 5,
      "fly_in_s" => 0.175,
      "fly_out_s" => 0.15
    },
    "character" => {
      "bottom_cqi" => 2,
      "left_cqi" => 2,
      "width_pct" => 46,
      "rotate_deg" => -3
    }
  }.freeze

  def slug = SLUG
  def name = NAME
  def guide_slug = GUIDE_SLUG
  def cta_text = CTA_TEXT
  def cta_href = CTA_HREF
  def overlay_duration = ANIMATION["card_s"]
  def still_hold_seconds = ANIMATION["still_hold_s"]
  def cta_hold_seconds = ANIMATION["cta_hold_s"]
  def transition_fade_seconds = ANIMATION["transition_fade_s"]
  def animation = ANIMATION
  def animation_json = JSON.pretty_generate(ANIMATION)
  def guide = Guide.find_by!(slug: guide_slug)

  # Inline the ESM overlay_timeline.js for Ferrum (no asset server): strip import/export,
  # wrap as window.GuidePromoOverlay with UMD gsap + lottie already on the page.
  def self.ferrum_overlay_js
    body = OVERLAY_TIMELINE_JS.read
      .gsub(/^import .+\n/, "")
      .gsub(/^export /, "")
    <<~JS
      window.GuidePromoOverlay = (function (gsap, lottie) {
      #{body}
        return {
          build: function (root, params) { return buildOverlayTimeline(root, params, gsap, lottie); },
          overlayDuration: overlayDuration,
          mapEase: mapEase,
          applyStickerLayout: function (root, params) { return applyStickerLayout(root, params, gsap); },
          settleOverlayStatic: function (root, params) { return settleOverlayStatic(root, params, gsap); }
        };
      })(window.gsap, window.lottie);
    JS
  end

  # `export default {…}` → bare JSON object for `window.__guidePromoStarBurst = …`.
  def self.star_burst_json
    STAR_BURST_JS.read.sub(/\A(?:\/\/.*\n)*export default\s*/, "").sub(/\s*\z/, "")
  end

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
      image: current, from: nil, to: nil, text: nil, href: nil, video: nil, confused: rules.any?)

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
        image: current, from: nil, to: nil, text: nil, href: nil, video: nil, confused: i + 1 < rules.size)
    end

    scenes << Scene.new(slug: "cta", kind: :cta, label: "CTA — guide",
      image: current, from: nil, to: nil, text: cta_text, href: cta_href, video: nil)
    scenes
  end
end
