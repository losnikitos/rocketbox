import { Controller } from "@hotwired/stimulus"
import { buildOverlayTimeline } from "guide_promo/overlay_timeline"

// Continuous Studio post preview: timeline segments (one per scene) with scrub + play.
// Single clock (`this.time`); playhead/UI derive from it. ?scene= is initial seek only.
export default class extends Controller {
  static targets = [
    "scene", "segment", "playhead", "timeLabel", "sceneLabel",
    "playButton", "playLabel", "track", "xfade", "viewport", "starBurst"
  ]
  static values = {
    animation: Object,
    startSlug: String,
    total: Number
  }

  connect() {
    this.time = 0
    this.playing = false
    this.raf = null
    this.lastTs = null
    this.scrubbing = false
    this.pendingSeeks = new WeakMap()
    this.timelines = new Map()
    this.starBurst = this.hasStarBurstTarget ? JSON.parse(this.starBurstTarget.textContent) : null
    this.buildOverlayTimelines()
    this.bindVideoSeeked()
    const start = this.segmentBySlug(this.startSlugValue)
    this.seek(start ? start.start : 0)
  }

  disconnect() {
    this.stopClock()
    this.unbindScrub()
    this.timelines.forEach((tl) => tl.kill())
    this.timelines.clear()
  }

  buildOverlayTimelines() {
    this.sceneTargets.forEach((el) => {
      const root = el.querySelector("[data-guide-promo-root]")
      if (!root) return
      const tl = buildOverlayTimeline(root, this.animationValue, this.starBurst)
      if (tl) {
        tl.pause(0)
        this.timelines.set(el.dataset.slug, tl)
      }
    })
  }

  bindVideoSeeked() {
    this.sceneTargets.forEach((el) => {
      const video = el.querySelector("video")
      if (!video || video.dataset.previewSeekBound) return
      video.dataset.previewSeekBound = "1"
      video.addEventListener("seeked", () => this.flushPendingSeek(video))
    })
  }

  togglePlay() {
    this.playing ? this.pause() : this.play()
  }

  play() {
    if (this.totalValue <= 0) return
    if (this.time >= this.totalValue) this.time = 0
    this.playing = true
    this.lastTs = null
    this.applyTime()
    this.raf = requestAnimationFrame((ts) => this.tick(ts))
    this.renderChrome()
  }

  pause() {
    this.playing = false
    this.stopClock()
    this.syncVideos(false)
    this.renderChrome()
  }

  stopClock() {
    if (this.raf) cancelAnimationFrame(this.raf)
    this.raf = null
    this.lastTs = null
  }

  tick(ts) {
    if (!this.playing) return
    if (this.lastTs == null) this.lastTs = ts
    const dt = (ts - this.lastTs) / 1000
    this.lastTs = ts
    this.time = Math.min(this.totalValue, this.time + dt)
    this.applyTime()
    if (this.time >= this.totalValue) {
      this.time = this.totalValue
      this.pause()
      return
    }
    this.raf = requestAnimationFrame((t) => this.tick(t))
  }

  scrubStart(event) {
    this.scrubbing = true
    if (this.playing) this.pause()
    this.scrub(event)
    window.addEventListener("pointermove", this._onScrubMove = (e) => this.scrub(e))
    window.addEventListener("pointerup", this._onScrubEnd = () => this.scrubEnd(), { once: true })
  }

  scrubEnd() {
    this.unbindScrub()
    this.scrubbing = false
  }

  unbindScrub() {
    if (this._onScrubMove) window.removeEventListener("pointermove", this._onScrubMove)
    this._onScrubMove = null
    this._onScrubEnd = null
  }

  scrub(event) {
    if (!this.hasTrackTarget || this.totalValue <= 0) return
    const rect = this.trackTarget.getBoundingClientRect()
    const ratio = Math.min(1, Math.max(0, (event.clientX - rect.left) / rect.width))
    this.seek(ratio * this.totalValue)
  }

  seek(time) {
    this.time = Math.min(this.totalValue, Math.max(0, time))
    this.applyTime()
  }

  applyTime() {
    const active = this.segmentAt(this.time)
    this.sceneTargets.forEach((el) => {
      const on = active && el.dataset.slug === active.slug
      // Tailwind `aria-hidden:invisible` matches [aria-hidden=true] only — never leave a bare flag.
      if (on) el.removeAttribute("aria-hidden")
      else el.setAttribute("aria-hidden", "true")
      if (!on) {
        this.pauseSceneMedia(el)
        return
      }
      const local = Math.max(0, this.time - Number(el.dataset.start || 0))
      this.applySceneLocal(el, local)
    })
    this.segmentTargets.forEach((el) => {
      el.setAttribute("aria-selected", String(active && el.dataset.slug === active.slug))
    })
    this.renderChrome(active)
  }

  applySceneLocal(el, local) {
    const duration = Number(el.dataset.duration || 0)
    const kind = el.dataset.kind

    // Overlays and stills that play the confused sticker have a GSAP timeline.
    const tl = this.timelines.get(el.dataset.slug)
    if (tl) {
      // Seek while paused — never kill; works forward and backward.
      tl.pause()
      tl.seek(local, false)
      return
    }

    if (kind === "transition") {
      const video = el.querySelector("video")
      if (video) {
        this.applyVideoLocal(video, local, duration)
        return
      }
      const xfade = el.querySelector("[data-post-preview-target='xfade']") || el.querySelector("[data-xfade]")?.parentElement
      if (xfade) {
        const to = xfade.querySelector('[data-xfade="to"]')
        const ratio = duration > 0 ? Math.min(1, local / duration) : 0
        if (to) to.style.opacity = String(ratio)
      }
    }
  }

  applyVideoLocal(video, local, duration) {
    const max = Number.isFinite(video.duration) && video.duration > 0 ? video.duration : duration
    const t = Math.min(max || 0, Math.max(0, local))
    if (!Number.isFinite(t)) return

    if (this.playing && !this.scrubbing) {
      // Let the element play; only correct large drift (avoids seek thrash / freeze).
      if (Math.abs((video.currentTime || 0) - t) > 0.35) this.seekVideo(video, t)
      if (video.paused) video.play().catch(() => {})
      return
    }

    this.seekVideo(video, t)
  }

  // Pause-before-seek + queue while seeking — browsers drop reverse seeks otherwise.
  seekVideo(video, t) {
    if (!video.paused) video.pause()
    if (video.seeking) {
      this.pendingSeeks.set(video, t)
      return
    }
    if (Math.abs((video.currentTime || 0) - t) < 0.04) return
    try {
      video.currentTime = t
    } catch (_) {
      this.pendingSeeks.set(video, t)
    }
  }

  flushPendingSeek(video) {
    if (!this.pendingSeeks.has(video)) return
    const t = this.pendingSeeks.get(video)
    this.pendingSeeks.delete(video)
    if (Math.abs((video.currentTime || 0) - t) < 0.04) return
    try {
      video.currentTime = t
    } catch (_) { /* ignore */ }
  }

  pauseSceneMedia(el) {
    const video = el.querySelector("video")
    if (video && !video.paused) video.pause()
  }

  syncVideos(play) {
    const active = this.segmentAt(this.time)
    if (!active) return
    const el = this.sceneTargets.find((s) => s.dataset.slug === active.slug)
    const video = el?.querySelector("video")
    if (!video) return
    if (play) video.play().catch(() => {})
    else video.pause()
  }

  segmentAt(time) {
    const list = this.segmentTargets
    if (!list.length) return null
    const last = list[list.length - 1]
    for (const el of list) {
      const start = Number(el.dataset.start || 0)
      const duration = Number(el.dataset.duration || 0)
      const end = start + duration
      if (time < end || el === last) {
        return { slug: el.dataset.slug, start, duration, label: el.getAttribute("aria-label") }
      }
    }
    return null
  }

  segmentBySlug(slug) {
    const el = this.segmentTargets.find((s) => s.dataset.slug === slug)
    if (!el) return null
    return { slug: el.dataset.slug, start: Number(el.dataset.start || 0), duration: Number(el.dataset.duration || 0) }
  }

  renderChrome(active = this.segmentAt(this.time)) {
    if (this.hasPlayheadTarget && this.hasTrackTarget && this.totalValue > 0) {
      const x = (this.time / this.totalValue) * this.trackTarget.offsetWidth
      this.playheadTarget.style.left = `${x}px`
    }
    if (this.hasTimeLabelTarget) {
      this.timeLabelTarget.textContent = `${this.time.toFixed(2)}s / ${this.totalValue.toFixed(2)}s`
    }
    if (this.hasSceneLabelTarget) {
      this.sceneLabelTarget.textContent = active?.label || ""
    }
    if (this.hasPlayLabelTarget) {
      this.playLabelTarget.textContent = this.playing ? "Pause" : "Play"
    }
    if (this.hasPlayButtonTarget) {
      this.playButtonTarget.setAttribute("aria-label", this.playing ? "Pause" : "Play")
    }
  }
}
