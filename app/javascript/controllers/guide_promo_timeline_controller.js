import { Controller } from "@hotwired/stimulus"

// Author guide-promo overlay motion: timeline + live preview + JSON export.
// Params live in-page / localStorage only — never persisted to the DB.
export default class extends Controller {
  static targets = [
    "preview", "stage", "style", "playhead", "timeLabel", "json",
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
    this.scrubbing = false
    this.syncFields()
    this.render({ restart: true })
  }

  disconnect() {
    this.stopClock()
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
    return Number(this.params.confused_s) + Number(this.params.card_s)
  }

  change(event) {
    const input = event.target
    const path = input.dataset.path
    if (!path) return
    const value = input.type === "number" ? Number(input.value) : input.value
    this.setPath(path, value)
    this.persist()
    this.render({ restart: true })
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
    this.render({ restart: true })
  }

  selectScene(event) {
    this.scene = event.currentTarget.dataset.scene
    this.pause()
    this.applyLayout()
    this.renderChrome()
  }

  togglePlay() {
    this.playing ? this.pause() : this.play()
  }

  play() {
    if (this.scene !== "overlay") {
      this.scene = "overlay"
      this.applyLayout()
    }
    this.playing = true
    this.lastTs = null
    this.seekAnimations(this.time)
    this.setPlayState("running")
    this.raf = requestAnimationFrame((ts) => this.tick(ts))
    this.renderChrome()
  }

  pause() {
    this.playing = false
    this.stopClock()
    this.setPlayState("paused")
    this.seekAnimations(this.time)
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
    // On loop wrap, re-seek so CSS animation restarts with the clock.
    if (this.time < dt) this.seekAnimations(this.time)
    this.renderChrome()
    this.raf = requestAnimationFrame((t) => this.tick(t))
  }

  scrubStart(event) {
    this.scrubbing = true
    this.scrub(event)
    window.addEventListener("pointermove", this._onScrubMove = (e) => this.scrub(e))
    window.addEventListener("pointerup", this._onScrubEnd = () => this.scrubEnd(), { once: true })
  }

  scrubEnd() {
    this.scrubbing = false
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
      this.setPlayState("paused")
      this.seekAnimations(this.time)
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

  render({ restart = false } = {}) {
    this.injectKeyframes()
    this.renderTracks()
    this.applyLayout()
    if (restart || !this.playing) {
      this.setPlayState(this.playing ? "running" : "paused")
      this.seekAnimations(this.time)
    }
    this.renderChrome()
    if (this.hasJsonTarget) this.jsonTarget.value = this.exportText()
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
    const left = (start / total) * 100
    const width = ((end - start) / total) * 100
    el.style.left = `${left}%`
    el.style.width = `${width}%`
  }

  animatedEls() {
    return this.stageTarget.querySelectorAll(".gpt-confused, .gpt-idea, .gpt-card")
  }

  setPlayState(state) {
    this.animatedEls().forEach((el) => { el.style.animationPlayState = state })
  }

  // Negative delay seeks a paused/running CSS animation to `time` without re-injecting keyframes.
  seekAnimations(time) {
    const total = this.duration()
    this.animatedEls().forEach((el) => {
      el.style.animation = "none"
      // Force reflow so the next animation assignment restarts cleanly.
      void el.offsetWidth
      const name = el.classList.contains("gpt-confused") ? "gpt-confused"
        : el.classList.contains("gpt-idea") ? "gpt-idea" : "gpt-card"
      const easing = this.params.easing || "linear"
      el.style.animation = `${name} ${total}s ${easing} both`
      el.style.animationDelay = `-${time}s`
      el.style.animationPlayState = this.playing ? "running" : "paused"
    })
  }

  injectKeyframes() {
    const p = this.params
    const total = this.duration()
    const easing = p.easing || "linear"
    const confusedEndPct = (Number(p.confused_s) / total) * 100
    const cIn = (Number(p.confused.fly_in_s) / total) * 100
    const cOutStart = confusedEndPct - (Number(p.confused.fly_out_s) / total) * 100
    const ideaStart = Math.max(0, Number(p.confused_s) - Number(p.idea.overlap_s || 0))
    const ideaStartPct = (ideaStart / total) * 100
    const iInEnd = ideaStartPct + (Number(p.idea.fly_in_s) / total) * 100
    const iOutStart = 100 - (Number(p.idea.fly_out_s) / total) * 100
    const cardInEnd = ideaStartPct + (Number(p.card.fly_in_s) / total) * 100
    const cardOutStart = 100 - (Number(p.card.fly_out_s) / total) * 100
    const cy = p.confused.from_y_pct
    const iy = p.idea.from_y_pct
    const cardY = p.card.from_y_pct
    const rot = p.card.rotate_deg

    this.styleTarget.textContent = `
      .gpt-preview[data-scene="overlay"] .gpt-confused {
        animation: gpt-confused ${total}s ${easing} both paused;
      }
      .gpt-preview[data-scene="overlay"] .gpt-idea {
        animation: gpt-idea ${total}s ${easing} both paused;
      }
      .gpt-preview[data-scene="overlay"] .gpt-card {
        animation: gpt-card ${total}s ${easing} both paused;
      }
      .gpt-preview[data-scene="cta"] .gpt-confused,
      .gpt-preview[data-scene="cta"] .gpt-idea,
      .gpt-preview[data-scene="cta"] .gpt-card { display: none !important; }
      .gpt-preview[data-scene="overlay"] .gpt-character { display: none !important; }
      .gpt-preview[data-scene="cta"] .gpt-character { display: block !important; }
      @keyframes gpt-confused {
        0% { transform: translateY(${cy}%); opacity: 0; }
        ${cIn}% { transform: translateY(0); opacity: 1; }
        ${Math.max(cIn, cOutStart)}% { transform: translateY(0); opacity: 1; }
        ${confusedEndPct}%, 100% { transform: translateY(${cy}%); opacity: 0; }
      }
      @keyframes gpt-idea {
        0%, ${ideaStartPct}% { transform: translateY(${iy}%); opacity: 0; }
        ${iInEnd}% { transform: translateY(0); opacity: 1; }
        ${iOutStart}% { transform: translateY(0); opacity: 1; }
        100% { transform: translateY(${iy}%); opacity: 0; }
      }
      @keyframes gpt-card {
        0%, ${ideaStartPct}% { transform: translateY(${cardY}%) rotate(${rot}deg); opacity: 0; }
        ${cardInEnd}% { transform: translateY(0) rotate(${rot}deg); opacity: 1; }
        ${cardOutStart}% { transform: translateY(0) rotate(${rot}deg); opacity: 1; }
        100% { transform: translateY(${cardY}%) rotate(${rot}deg); opacity: 0; }
      }
    `
  }

  applyLayout() {
    const stage = this.stageTarget
    stage.dataset.scene = this.scene

    const confused = stage.querySelector(".gpt-confused")
    const idea = stage.querySelector(".gpt-idea")
    const character = stage.querySelector(".gpt-character")
    if (confused) {
      confused.style.bottom = `${this.params.confused.bottom_cqi}cqi`
      confused.style.right = `${this.params.confused.right_cqi}cqi`
      confused.style.width = `${this.params.confused.width_pct}%`
    }
    if (idea) {
      idea.style.bottom = `${this.params.idea.bottom_cqi}cqi`
      idea.style.right = `${this.params.idea.right_cqi}cqi`
      idea.style.width = `${this.params.idea.width_pct}%`
    }
    if (character) {
      character.style.bottom = `${this.params.character.bottom_cqi}cqi`
      character.style.left = `${this.params.character.left_cqi}cqi`
      character.style.width = `${this.params.character.width_pct}%`
      character.style.transform = `rotate(${this.params.character.rotate_deg}deg)`
    }
  }
}
