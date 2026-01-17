import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { url: String }

  async copy() {
    const url = this.urlValue || window.location.href

    try {
      await navigator.clipboard.writeText(url)
      this.showToast("Link copied to clipboard")
    } catch (err) {
      this.fallbackCopy(url)
    }
  }

  fallbackCopy(text) {
    const textarea = document.createElement("textarea")
    textarea.value = text
    textarea.style.position = "fixed"
    textarea.style.opacity = "0"
    document.body.appendChild(textarea)
    textarea.select()
    document.execCommand("copy")
    document.body.removeChild(textarea)
    this.showToast("Link copied to clipboard")
  }

  showToast(message) {
    const toast = document.createElement("div")
    toast.className = "fixed top-4 right-4 z-[60] bg-warm-900 text-white px-4 py-3 rounded-lg shadow-lg text-sm"
    toast.textContent = message
    document.body.appendChild(toast)

    setTimeout(() => {
      toast.classList.add("opacity-0", "transition-opacity", "duration-300")
      setTimeout(() => toast.remove(), 300)
    }, 2000)
  }
}
