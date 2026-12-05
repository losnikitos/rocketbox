import gsap from "gsap"

// Sole guide-promo overlay motion source (Posts Preview importmap + Ferrum via
// Preset::GuidePromo.ferrum_overlay_js, which strips the import/exports below).
// Params: Preset::GuidePromo::ANIMATION.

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

export function applyStickerLayout(root, params, gsapLib = gsap) {
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const character = root.querySelector(".sticker-character, .gpt-character")
  // Same bottom-right slot for confused → idea so the swap stays in place.
  const slot = params.confused || params.idea
  if (confused && slot) {
    confused.style.bottom = `${slot.bottom_cqi}cqi`
    confused.style.right = `${slot.right_cqi}cqi`
    confused.style.width = `${slot.width_pct}%`
  }
  if (idea && slot) {
    idea.style.bottom = `${slot.bottom_cqi}cqi`
    idea.style.right = `${slot.right_cqi}cqi`
    idea.style.width = `${slot.width_pct}%`
  }
  if (character) {
    character.style.bottom = `${params.character.bottom_cqi}cqi`
    character.style.left = `${params.character.left_cqi}cqi`
    character.style.width = `${params.character.width_pct}%`
    gsapLib.set(character, { rotation: params.character.rotate_deg, transformOrigin: "bottom center" })
  }
}

// Build a paused GSAP timeline for overlay fly-in/out. Returns null if no sticker nodes.
// Confused flies in, then crossfades in-place to idea (same slot); rule card fades in place with the swap.
export function buildOverlayTimeline(root, params, gsapLib = gsap) {
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const card = root.querySelector(".rule-card, .gpt-card")
  if (!confused && !idea && !card) return null

  applyStickerLayout(root, params, gsapLib)

  const ease = mapEase(params.easing)
  const confusedS = Number(params.confused_s)
  const total = overlayDuration(params)
  const swapStart = Math.max(0, confusedS - Number(params.idea?.overlap_s || 0))
  const tl = gsapLib.timeline({ paused: true, defaults: { ease } })

  if (confused) {
    const c = params.confused
    gsapLib.set(confused, { yPercent: c.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
    tl.to(confused, { yPercent: 0, opacity: 1, duration: Number(c.fly_in_s) }, 0)
    // Fade out in place — no fly-down; idea takes the same slot.
    tl.to(confused, { opacity: 0, duration: Number(c.fly_out_s) }, swapStart)
  }

  if (idea) {
    const i = params.idea
    // Park in the settled slot; only opacity swaps in (no fly-up from below).
    gsapLib.set(idea, { yPercent: 0, opacity: 0, transformOrigin: "bottom center" })
    tl.to(idea, { opacity: 1, duration: Number(i.fly_in_s) }, swapStart)
    tl.to(idea, { yPercent: i.from_y_pct, opacity: 0, duration: Number(i.fly_out_s) },
      Math.max(swapStart, total - Number(i.fly_out_s)))
  }

  if (card) {
    const c = params.card
    // Settled pose from the start; opacity-only appear/disappear (no fly-up from bottom).
    gsapLib.set(card, { yPercent: 0, opacity: 0, rotation: c.rotate_deg, transformOrigin: "center center" })
    tl.to(card, { opacity: 1, duration: Number(c.fly_in_s) }, swapStart)
    tl.to(card, { opacity: 0, duration: Number(c.fly_out_s) },
      Math.max(swapStart, total - Number(c.fly_out_s)))
  }

  // Pad to total duration so Ferrum scrub covers the full hold.
  if (tl.duration() < total) tl.set({}, {}, total)
  return tl
}

export function settleOverlayStatic(root, params, gsapLib = gsap) {
  applyStickerLayout(root, params, gsapLib)
  const confused = root.querySelector(".sticker-confused, .gpt-confused")
  const idea = root.querySelector(".sticker-idea, .gpt-idea")
  const card = root.querySelector(".rule-card, .gpt-card")
  if (confused) gsapLib.set(confused, { opacity: 0, yPercent: 0 })
  if (idea) gsapLib.set(idea, { opacity: 1, yPercent: 0 })
  if (card) gsapLib.set(card, { opacity: 1, yPercent: 0, rotation: params.card.rotate_deg })
}
