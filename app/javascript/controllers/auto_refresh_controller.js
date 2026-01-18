import { Controller } from "@hotwired/stimulus"

// Automatically refreshes a Turbo Frame at a specified interval
// Usage: data-controller="auto-refresh" data-auto-refresh-interval-value="2000"
export default class extends Controller {
  static values = {
    interval: { type: Number, default: 3000 }
  }

  connect() {
    this.startRefreshing()
  }

  disconnect() {
    this.stopRefreshing()
  }

  startRefreshing() {
    this.refreshTimer = setInterval(() => {
      this.refresh()
    }, this.intervalValue)
  }

  stopRefreshing() {
    if (this.refreshTimer) {
      clearInterval(this.refreshTimer)
    }
  }

  refresh() {
    // Find the turbo frame and reload it
    const frame = this.element.closest("turbo-frame") || this.element.querySelector("turbo-frame")
    if (frame) {
      frame.reload()
    } else {
      // Fallback: reload via src if it's a turbo-frame element itself
      if (this.element.tagName === "TURBO-FRAME") {
        this.element.reload()
      }
    }
  }
}
