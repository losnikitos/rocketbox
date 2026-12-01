import { Controller } from "@hotwired/stimulus"
import gsap from "gsap"
import {
  buildOverlayTimeline,
  applyStickerLayout,
  overlayDuration,
  settleOverlayStatic
} from "guide_promo/overlay_timeline"

// Author guide-promo overlay motion with GSAP: timeline + live preview + JSON export.
// Params live in-page / localStorage only — never persisted to the DB.
export default class extends Controller {
  static targets = [
    "preview", "stage", "playhead", "timeLabel", "json",
    "confusedTrack", "ideaTrack", "cardTrack", "field", "sceneTab"
  ]
  static values = {
    defaults: Object,
    storageKey: { type: String, default: "rocketbox.guide-promo.animation" }
  }

  connect() {
    this.params = this.load()
    this.time = 0
    this.playing = false
    this.scene = "overlay"
    this.raf = null
    this.lastTs = null
    this.timeline = null
    this.syncFields()
    this.rebuildTimeline()
    this.renderChrome()
  }

  disconnect() {
    this.stopClock()
    this.timeline?.kill()
  }

  load() {
    try {
      const raw = localStorage.getItem(this.storageKeyValue)
      if (raw) return this.merge(this.defaultsValue, JSON.parse(raw))
    } catch (_) { /* ignore bad storage */ }
    return structuredClone(this.defaultsValue)
  }

  merge(base, patch) {
    const out = structuredClone(base)
    for (const [key, value] of Object.entries(patch || {})) {
      if (value && typeof value === "object" && !Array.isArray(value) && out[key] && typeof out[key] === "object") {
        out[key] = this.merge(out[key], value)
      } else if (value !== undefined) {
        out[key] = value
      }
    }
    out.preset = base.preset
    out.version = base.version
    return out
  }

  persist() {
    localStorage.setItem(this.storageKeyValue, JSON.stringify(this.params))
  }

  duration() {
    return overlayDuration(this.params)
  }

  change(event) {
    const input = event.target
    const path = input.dataset.path
    if (!path) return
    const value = input.type === "number" ? Number(input.value) : input.value
    this.setPath(path, value)
    this.persist()
    this.rebuildTimeline()
    this.renderChrome()
  }

  setPath(path, value) {
    const keys = path.split(".")
    let cursor = this.params
    for (let i = 0; i < keys.length - 1; i++) cursor = cursor[keys[i]]
    cursor[keys[keys.length - 1]] = value
  }

  reset() {
    this.params = structuredClone(this.defaultsValue)
    this.persist()
    this.time = 0
    this.syncFields()
    this.rebuildTimeline()
    this.renderChrome()
  }

  selectScene(event) {
    this.scene = event.currentTarget.dataset.scene
    this.pause()
    this.applyScene()
    this.renderChrome()
  }

  togglePlay() {
    this.playing ? this.pause() : this.play()
  }

  play() {
    if (this.scene !== "overlay") {
      this.scene = "overlay"
      this.applyScene()
    }
    this.playing = true
    this.lastTs = null
    this.timeline?.pause()
    this.timeline?.seek(this.time)
    this.raf = requestAnimationFrame((ts) => this.tick(ts))
    this.renderChrome()
  }

  pause() {
    this.playing = false
    this.stopClock()
    this.timeline?.pause()
    this.timeline?.seek(this.time)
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
    const total = this.duration()
    this.time = (this.time + dt) % total
    this.timeline?.seek(this.time)
    this.renderChrome()
    this.raf = requestAnimationFrame((t) => this.tick(t))
  }

  scrubStart(event) {
    this.scrub(event)
    window.addEventListener("pointermove", this._onScrubMove = (e) => this.scrub(e))
    window.addEventListener("pointerup", this._onScrubEnd = () => this.scrubEnd(), { once: true })
  }

  scrubEnd() {
    if (this._onScrubMove) window.removeEventListener("pointermove", this._onScrubMove)
    this._onScrubMove = null
  }

  scrub(event) {
    const timeline = this.playheadTarget.parentElement
    const firstLane = timeline.querySelector(".relative.h-7") || timeline
    const laneRect = firstLane.getBoundingClientRect()
    const ratio = Math.min(1, Math.max(0, (event.clientX - laneRect.left) / laneRect.width))
    this.time = ratio * this.duration()
    if (this.playing) this.pause()
    else {
      this.timeline?.pause()
      this.timeline?.seek(this.time)
      this.renderChrome()
    }
  }

  async copy(event) {
    const text = this.exportText()
    try {
      await navigator.clipboard.writeText(text)
      this.flashCopy(event.currentTarget, "Copied")
    } catch (_) {
      this.jsonTarget.select()
      this.flashCopy(event.currentTarget, "Select + ⌘C")
    }
  }

  download() {
    const blob = new Blob([this.exportText()], { type: "application/json" })
    const url = URL.createObjectURL(blob)
    const a = document.createElement("a")
    a.href = url
    a.download = "guide-promo-animation.json"
    a.click()
    URL.revokeObjectURL(url)
  }

  exportText() {
    return `${JSON.stringify(this.params, null, 2)}\n`
  }

  flashCopy(button, label) {
    if (!button) return
    const prev = button.textContent
    button.textContent = label
    setTimeout(() => { button.textContent = prev }, 1200)
  }

  syncFields() {
    this.fieldTargets.forEach((input) => {
      const value = this.getPath(input.dataset.path)
      if (value !== undefined && value !== null) input.value = value
    })
  }

  getPath(path) {
    return path.split(".").reduce((acc, key) => (acc == null ? acc : acc[key]), this.params)
  }

  rebuildTimeline() {
    this.timeline?.kill()
    this.applyScene()
    if (this.scene === "overlay") {
      this.timeline = buildOverlayTimeline(this.stageTarget, this.params)
      this.timeline?.seek(this.time)
    } else {
      this.timeline = null
    }
    this.renderTracks()
    if (this.hasJsonTarget) this.jsonTarget.value = this.exportText()
  }

  applyScene() {
    this.stageTarget.dataset.scene = this.scene
    applyStickerLayout(this.stageTarget, this.params)
    if (this.scene === "cta") {
      this.timeline?.kill()
      this.timeline = null
      settleOverlayStatic(this.stageTarget, this.params)
      // Hide overlay stickers / show character via CSS data-scene rules.
    }
  }

  renderChrome() {
    const total = this.duration()
    if (this.hasPlayheadTarget) {
      const firstLane = this.element.querySelector(".relative.h-7")
      const timeline = this.playheadTarget.parentElement
      if (firstLane && timeline) {
        const laneLeft = firstLane.getBoundingClientRect().left - timeline.getBoundingClientRect().left
        const x = laneLeft + (this.time / total) * firstLane.offsetWidth
        this.playheadTarget.style.left = `${x}px`
      }
    }
    if (this.hasTimeLabelTarget) {
      this.timeLabelTarget.textContent = `${this.time.toFixed(2)}s / ${total.toFixed(2)}s`
    }
    this.sceneTabTargets.forEach((tab) => {
      tab.setAttribute("aria-selected", String(tab.dataset.scene === this.scene))
    })
  }

  renderTracks() {
    const total = this.duration()
    const confusedEnd = Number(this.params.confused_s)
    const ideaStart = Math.max(0, confusedEnd - Number(this.params.idea.overlap_s || 0))
    this.paintLane(this.confusedTrackTarget, 0, confusedEnd, total)
    this.paintLane(this.ideaTrackTarget, ideaStart, total, total)
    this.paintLane(this.cardTrackTarget, ideaStart, total, total)
  }

  paintLane(el, start, end, total) {
    el.style.left = `${(start / total) * 100}%`
    el.style.width = `${((end - start) / total) * 100}%`
  }
}
