import { test } from "node:test"
import assert from "node:assert/strict"
import { readFile } from "node:fs/promises"
import { SourceTextModule, SyntheticModule } from "node:vm"

async function controller({ burst = false, still = false } = {}) {
  const timeline = {
    seeks: [], killed: false, tweens: [],
    to(...args) { this.tweens.push(args); return this },
    set() { return this },
    fromTo() { return this },
    duration() { return 0 },
    pause() { return this },
    seek(...args) { this.seeks.push(args); return this },
    kill() { this.killed = true }
  }
  const listeners = {}
  const lottie = {
    totalFrames: 30, destroyed: false,
    addEventListener(name, callback) { listeners[name] = callback },
    destroy() { this.destroyed = true }
  }
  const modules = {
    "@hotwired/stimulus": { Controller: class { dispatch(name) { this.events.push(name) } } },
    gsap: { default: { set() {}, timeline: () => timeline } },
    "lottie-web": { default: { loadAnimation: () => lottie } }
  }
  const source = await readFile(new URL("../../app/javascript/controllers/guide_promo_controller.js", import.meta.url), "utf8")
  const module = new SourceTextModule(source)
  await module.link((name) => {
    const exports = modules[name]
    return new SyntheticModule(Object.keys(exports), function () {
      for (const [key, value] of Object.entries(exports)) this.setExport(key, value)
    })
  })
  await module.evaluate()
  const instance = new module.namespace.default()
  instance.events = []
  Object.assign(instance, {
    hasConfusedTarget: true, confusedTarget: {},
    hasIdeaTarget: !still, ideaTarget: {},
    hasCardTarget: !still, cardTarget: {},
    hasBurstTarget: burst, burstTarget: { replaceChildren() {} },
    hasStarBurstTarget: burst, starBurstTarget: { textContent: "{}" },
    animationValue: {
      easing: "linear", card_s: 2, still_hold_s: 1, confused_at_s: 0,
      confused: { fly_in_s: 0.15, fly_out_s: 0.15, from_y_pct: 120 },
      idea: { fly_in_s: 0.175, fly_out_s: 0.15, from_y_pct: 120 },
      card: { rotate_deg: 5, fly_in_s: 0.175, fly_out_s: 0.15 }
    }
  })
  return { instance, timeline, lottie, listeners }
}

test("still animation seeks forward and backward while paused", async () => {
  const { instance, timeline } = await controller({ still: true })
  instance.connect()
  await instance.ready
  instance.seek(0.8)
  instance.seek(0.05)
  assert.deepEqual(timeline.seeks, [[0, false], [0.8, false], [0.05, false]])
  assert.equal(timeline.tweens.length, 1)
  assert.deepEqual(instance.events, ["ready"])
  instance.disconnect()
  assert.equal(timeline.killed, true)
})

test("Lottie readiness delays the timeline and preserves the latest pending seek", async () => {
  const { instance, timeline, lottie, listeners } = await controller({ burst: true })
  instance.connect()
  instance.seek(1.2)
  assert.equal(instance.timeline, undefined)
  assert.deepEqual(instance.events, [])
  listeners.DOMLoaded()
  await instance.ready
  assert.deepEqual(timeline.seeks, [[1.2, false]])
  assert.equal(timeline.tweens.length, 5)
  instance.disconnect()
  assert.equal(lottie.destroyed, true)
  assert.equal(timeline.killed, true)
})

test("disconnect during Lottie loading does not create a timeline or announce readiness", async () => {
  const { instance, timeline, listeners } = await controller({ burst: true })
  instance.connect()
  instance.disconnect()
  listeners.DOMLoaded()
  await instance.ready
  assert.equal(instance.timeline, undefined)
  assert.deepEqual(timeline.seeks, [])
  assert.deepEqual(instance.events, [])
})

test("Lottie failure rejects readiness and reports an animation error", async () => {
  const { instance, listeners } = await controller({ burst: true })
  instance.connect()
  listeners.data_failed()
  await assert.rejects(instance.ready, /Star burst failed to load/)
  assert.deepEqual(instance.events, ["error"])
})
