import gsap from "gsap"

// Shared guide-promo overlay motion (Studio authoring + Ferrum MP4 scrub).
// Params match Preset::GuidePromo::ANIMATION.

const EASE = {
  linear: "none",
  ease: "power1.inOut",
  "ease-in": "power1.in",
  "ease-out": "power1.out",
  "ease-in-out": "power1.inOut"
}

export function mapEase(name) {
  return EASE[name] || name || "none"
}

export function overlayDuration(params) {
  return Number(params.confused_s) + Number(params.card_s)
}

export function applyStickerLayout(root, params) {
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const character = root.querySelector(".sticker-character, .gpt-character")
  if (confused) {
    confused.style.bottom = `${params.confused.bottom_cqi}cqi`
    confused.style.right = `${params.confused.right_cqi}cqi`
    confused.style.width = `${params.confused.width_pct}%`
  }
  if (idea) {
    idea.style.bottom = `${params.idea.bottom_cqi}cqi`
    idea.style.right = `${params.idea.right_cqi}cqi`
    idea.style.width = `${params.idea.width_pct}%`
  }
  if (character) {
    character.style.bottom = `${params.character.bottom_cqi}cqi`
    character.style.left = `${params.character.left_cqi}cqi`
    character.style.width = `${params.character.width_pct}%`
    gsap.set(character, { rotation: params.character.rotate_deg, transformOrigin: "bottom center" })
  }
}

// Build a paused GSAP timeline for overlay fly-in/out. Returns null if no sticker nodes.
export function buildOverlayTimeline(root, params, gsapLib = gsap) {
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const card = root.querySelector(".rule-card, .gpt-card")
  if (!confused && !idea && !card) return null

  applyStickerLayout(root, params)

  const ease = mapEase(params.easing)
  const confusedS = Number(params.confused_s)
  const total = overlayDuration(params)
  const ideaStart = Math.max(0, confusedS - Number(params.idea.overlap_s || 0))
  const tl = gsapLib.timeline({ paused: true, defaults: { ease } })

  if (confused) {
    const c = params.confused
    gsapLib.set(confused, { yPercent: c.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
    tl.to(confused, { yPercent: 0, opacity: 1, duration: Number(c.fly_in_s) }, 0)
    tl.to(confused, { yPercent: c.from_y_pct, opacity: 0, duration: Number(c.fly_out_s) },
      Math.max(0, confusedS - Number(c.fly_out_s)))
  }

  if (idea) {
    const i = params.idea
    gsapLib.set(idea, { yPercent: i.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
    tl.to(idea, { yPercent: 0, opacity: 1, duration: Number(i.fly_in_s) }, ideaStart)
    tl.to(idea, { yPercent: i.from_y_pct, opacity: 0, duration: Number(i.fly_out_s) },
      Math.max(ideaStart, total - Number(i.fly_out_s)))
  }

  if (card) {
    const c = params.card
    gsapLib.set(card, { yPercent: c.from_y_pct, opacity: 0, rotation: c.rotate_deg, transformOrigin: "center center" })
    tl.to(card, { yPercent: 0, opacity: 1, rotation: c.rotate_deg, duration: Number(c.fly_in_s) }, ideaStart)
    tl.to(card, { yPercent: c.from_y_pct, opacity: 0, rotation: c.rotate_deg, duration: Number(c.fly_out_s) },
      Math.max(ideaStart, total - Number(c.fly_out_s)))
  }

  // Pad to total duration so Ferrum scrub covers the full hold.
  if (tl.duration() < total) tl.set({}, {}, total)
  return tl
}

export function settleOverlayStatic(root, params, gsapLib = gsap) {
  applyStickerLayout(root, params)
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const card = root.querySelector(".rule-card, .gpt-card")
  if (confused) gsapLib.set(confused, { opacity: 0, yPercent: params.confused.from_y_pct })
  if (idea) gsapLib.set(idea, { opacity: 1, yPercent: 0 })
  if (card) gsapLib.set(card, { opacity: 1, yPercent: 0, rotation: params.card.rotate_deg })
}
