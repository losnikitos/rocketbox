/* global gsap */
// Inlined into Ferrum canvas (UMD gsap on window). Keep in sync with overlay_timeline.js.
window.GuidePromoOverlay = (function () {
  const EASE = {
    linear: "none",
    ease: "power1.inOut",
    "ease-in": "power1.in",
    "ease-out": "power1.out",
    "ease-in-out": "power1.inOut"
  }

  function mapEase(name) {
    return EASE[name] || name || "none"
  }

  function overlayDuration(params) {
    return Number(params.confused_s) + Number(params.card_s)
  }

  function applyStickerLayout(root, params) {
    const confused = root.querySelector(".sticker-confused")
    const idea = root.querySelector(".sticker-idea")
    if (confused) {
      confused.style.bottom = params.confused.bottom_cqi + "cqi"
      confused.style.right = params.confused.right_cqi + "cqi"
      confused.style.width = params.confused.width_pct + "%"
    }
    if (idea) {
      idea.style.bottom = params.idea.bottom_cqi + "cqi"
      idea.style.right = params.idea.right_cqi + "cqi"
      idea.style.width = params.idea.width_pct + "%"
    }
  }

  function build(root, params) {
    const confused = root.querySelector(".sticker-confused")
    const idea = root.querySelector(".sticker-idea")
    const card = root.querySelector(".rule-card")
    if (!confused && !idea && !card) return null

    applyStickerLayout(root, params)

    const ease = mapEase(params.easing)
    const confusedS = Number(params.confused_s)
    const total = overlayDuration(params)
    const ideaStart = Math.max(0, confusedS - Number(params.idea.overlap_s || 0))
    const tl = gsap.timeline({ paused: true, defaults: { ease } })

    if (confused) {
      const c = params.confused
      gsap.set(confused, { yPercent: c.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
      tl.to(confused, { yPercent: 0, opacity: 1, duration: Number(c.fly_in_s) }, 0)
      tl.to(confused, { yPercent: c.from_y_pct, opacity: 0, duration: Number(c.fly_out_s) },
        Math.max(0, confusedS - Number(c.fly_out_s)))
    }

    if (idea) {
      const i = params.idea
      gsap.set(idea, { yPercent: i.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
      tl.to(idea, { yPercent: 0, opacity: 1, duration: Number(i.fly_in_s) }, ideaStart)
      tl.to(idea, { yPercent: i.from_y_pct, opacity: 0, duration: Number(i.fly_out_s) },
        Math.max(ideaStart, total - Number(i.fly_out_s)))
    }

    if (card) {
      const c = params.card
      gsap.set(card, { yPercent: c.from_y_pct, opacity: 0, rotation: c.rotate_deg, transformOrigin: "center center" })
      tl.to(card, { yPercent: 0, opacity: 1, rotation: c.rotate_deg, duration: Number(c.fly_in_s) }, ideaStart)
      tl.to(card, { yPercent: c.from_y_pct, opacity: 0, rotation: c.rotate_deg, duration: Number(c.fly_out_s) },
        Math.max(ideaStart, total - Number(c.fly_out_s)))
    }

    if (tl.duration() < total) tl.set({}, {}, total)
    return tl
  }

  return { build, overlayDuration, mapEase }
})()
