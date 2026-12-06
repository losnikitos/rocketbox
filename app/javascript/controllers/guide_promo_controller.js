import { Controller } from "@hotwired/stimulus"
import gsap from "gsap"
import lottie from "lottie-web"

const EASE = {
  linear: "none",
  ease: "power1.inOut",
  "ease-in": "power1.in",
  "ease-out": "power1.out",
  "ease-in-out": "power1.inOut"
}

// The same paused animation in Studio Preview and the public Ferrum canvas.
export default class extends Controller {
  static targets = ["confused", "idea", "card", "burst", "starBurst"]
  static values = { animation: Object }

  connect() {
    this.time ??= 0
    this.disconnected = false
    this.ready = this.prepare()
    this.ready.then(() => {
      if (!this.disconnected) this.dispatch("ready", { detail: { animation: this } })
    }).catch((error) => this.dispatch("error", { detail: { error } }))
  }

  disconnect() {
    this.disconnected = true
    this.timeline?.kill()
    this.burstAnimation?.destroy()
  }

  async prepare() {
    if (this.hasBurstTarget && this.hasStarBurstTarget) {
      this.burstTarget.replaceChildren()
      this.burstAnimation = lottie.loadAnimation({
        container: this.burstTarget,
        renderer: "svg",
        loop: false,
        autoplay: false,
        animationData: JSON.parse(this.starBurstTarget.textContent)
      })
      await new Promise((resolve, reject) => {
        if (this.burstAnimation.isLoaded) return resolve()
        this.burstAnimation.addEventListener("DOMLoaded", resolve)
        this.burstAnimation.addEventListener("data_failed", () => reject(new Error("Star burst failed to load")))
        this.burstAnimation.addEventListener("error", () => reject(new Error("Star burst failed to render")))
      })
    }
    if (this.disconnected) return
    this.timeline = this.buildTimeline()
    this.seek(this.time)
  }

  seek(time) {
    this.time = time
    this.timeline?.pause().seek(time, false)
  }

  buildTimeline() {
    const params = this.animationValue
    const confused = this.hasConfusedTarget ? this.confusedTarget : null
    const idea = this.hasIdeaTarget ? this.ideaTarget : null
    const card = this.hasCardTarget ? this.cardTarget : null
    const burst = this.hasBurstTarget ? this.burstTarget : null
    const ease = EASE[params.easing] || params.easing || "none"
    const swapStart = 0
    const tl = gsap.timeline({ paused: true, defaults: { ease } })

    if (confused && !idea && !card) {
      const c = params.confused
      const total = Number(params.still_hold_s)
      gsap.set(confused, { yPercent: c.from_y_pct, opacity: 0, transformOrigin: "bottom center" })
      tl.to(confused, { yPercent: 0, opacity: 1, duration: Number(c.fly_in_s) }, Number(params.confused_at_s))
      if (tl.duration() < total) tl.set({}, {}, total)
      return tl
    }

    const total = Number(params.card_s)

    if (confused) {
      const c = params.confused
      gsap.set(confused, { yPercent: 0, opacity: 1, transformOrigin: "bottom center" })
      // Fade out in place — no fly-down; idea takes the same slot.
      tl.to(confused, { opacity: 0, duration: Number(c.fly_out_s) }, swapStart)
    }

    if (idea) {
      const i = params.idea
      // Park in the settled slot; only opacity swaps in (no fly-up from below).
      gsap.set(idea, { yPercent: 0, opacity: 0, transformOrigin: "bottom center" })
      tl.to(idea, { opacity: 1, duration: Number(i.fly_in_s) }, swapStart)
      tl.to(idea, { yPercent: i.from_y_pct, opacity: 0, duration: Number(i.fly_out_s) },
        Math.max(swapStart, total - Number(i.fly_out_s)))
    }

    if (card) {
      const c = params.card
      // Settled pose from the start; opacity-only appear/disappear (no fly-up from bottom).
      gsap.set(card, { yPercent: 0, opacity: 0, rotation: c.rotate_deg, transformOrigin: "center center" })
      tl.to(card, { opacity: 1, duration: Number(c.fly_in_s) }, swapStart)
      tl.to(card, { opacity: 0, duration: Number(c.fly_out_s) },
        Math.max(swapStart, total - Number(c.fly_out_s)))
    }

    const anim = this.burstAnimation
    if (anim && burst && params.idea) {
      const burstS = Number(params.idea.burst_s || 1)
      const proxy = { frame: 0 }
      const last = Math.max(0, anim.totalFrames - 1)
      gsap.set(burst, { opacity: 0 })
      tl.set(burst, { opacity: 1 }, swapStart)
      tl.fromTo(proxy, { frame: 0 }, {
        frame: last,
        duration: burstS,
        ease: "none",
        onUpdate: () => anim.goToAndStop(proxy.frame, true)
      }, swapStart)
      // Hide once the burst finishes so the last frame doesn't linger.
      tl.set(burst, { opacity: 0 }, swapStart + burstS)
    }

    // Pad to total duration so Ferrum scrub covers the full hold.
    if (tl.duration() < total) tl.set({}, {}, total)
    return tl
  }
}
