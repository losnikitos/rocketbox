import { Controller } from "@hotwired/stimulus"

// Debounced semantic suggestions for public guide search.
export default class extends Controller {
  static targets = ["input", "list"]
  static values = {
    url: String,
    resultsUrl: String,
    debounce: { type: Number, default: 250 }
  }

  connect() {
    this.#index = -1
    this.#controller = null
  }

  disconnect() {
    clearTimeout(this.#timer)
    this.#controller?.abort()
  }

  onInput() {
    clearTimeout(this.#timer)
    const query = this.inputTarget.value.trim()
    if (query.length < 2) {
      this.#hide()
      return
    }
    this.#timer = setTimeout(() => this.#fetch(query), this.debounceValue)
  }

  onKeydown(event) {
    if (this.listTarget.hidden) return

    const items = this.#items()
    if (event.key === "ArrowDown") {
      event.preventDefault()
      this.#move(1, items)
    } else if (event.key === "ArrowUp") {
      event.preventDefault()
      this.#move(-1, items)
    } else if (event.key === "Enter" && this.#index >= 0 && items[this.#index]) {
      event.preventDefault()
      items[this.#index].click()
    } else if (event.key === "Escape") {
      this.#hide()
    }
  }

  submit() {
    this.#hide()
  }

  async #fetch(query) {
    this.#controller?.abort()
    this.#controller = new AbortController()
    try {
      const url = new URL(this.urlValue, window.location.origin)
      url.searchParams.set("q", query)
      const response = await fetch(url, {
        headers: { Accept: "application/json" },
        signal: this.#controller.signal
      })
      if (!response.ok) return
      const data = await response.json()
      this.#render(data.results || [])
    } catch (error) {
      if (error.name !== "AbortError") this.#hide()
    }
  }

  #render(results) {
    this.#index = -1
    if (!results.length) {
      this.#hide()
      return
    }

    this.listTarget.innerHTML = results.map((result) => {
      const kind = result.kind === "rule" ? "Rule" : "Chapter"
      const snippet = result.snippet
        ? `<span class="mt-0.5 block truncate text-[13px] font-medium text-ink-500">${this.#escape(result.snippet)}</span>`
        : ""
      return `<li role="option">
        <a href="${this.#escape(result.url)}" class="block px-3 py-2 no-underline hover:bg-stone-50 aria-selected:bg-stone-50" data-guide-search-target="item">
          <span class="text-[11px] font-semibold uppercase tracking-wide text-ink-400">${kind}</span>
          <span class="mt-0.5 block text-sm font-semibold text-ink-900">${this.#escape(result.title)}</span>
          ${snippet}
        </a>
      </li>`
    }).join("")

    this.listTarget.hidden = false
    this.listTarget.classList.remove("hidden")
    this.inputTarget.setAttribute("aria-expanded", "true")
  }

  #hide() {
    this.listTarget.hidden = true
    this.listTarget.classList.add("hidden")
    this.listTarget.innerHTML = ""
    this.inputTarget.setAttribute("aria-expanded", "false")
    this.#index = -1
  }

  #items() {
    return [...this.listTarget.querySelectorAll("a")]
  }

  #move(delta, items) {
    if (!items.length) return
    this.#index = (this.#index + delta + items.length) % items.length
    items.forEach((item, i) => item.setAttribute("aria-selected", i === this.#index ? "true" : "false"))
  }

  #escape(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
  }

  #timer
  #index
  #controller
}
