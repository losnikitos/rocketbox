import { Controller } from "@hotwired/stimulus"

// Frames post versions: swapping the rule select updates the prompt text under it.
export default class extends Controller {
  static targets = ["prompt"]
  static values = { prompts: Object }

  change({ target }) {
    const text = this.promptsValue[String(target.value)] ?? ""
    if (text) {
      this.promptTarget.textContent = text
      this.promptTarget.className = "whitespace-pre-wrap font-mono text-sm leading-relaxed text-ink-800"
    } else {
      this.promptTarget.textContent = "No prompt set."
      this.promptTarget.className = "text-sm text-ink-400"
    }
  }
}
