import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "dropzone", "fileList", "submit"]

  connect() {
    this.files = []
  }

  browse() {
    this.inputTarget.click()
  }

  select(event) {
    this.addFiles(Array.from(event.target.files))
  }

  dragover(event) {
    event.preventDefault()
    this.dropzoneTarget.classList.add("border-stone-500", "bg-stone-100")
  }

  dragleave(event) {
    event.preventDefault()
    this.dropzoneTarget.classList.remove("border-stone-500", "bg-stone-100")
  }

  drop(event) {
    event.preventDefault()
    this.dropzoneTarget.classList.remove("border-stone-500", "bg-stone-100")

    const files = Array.from(event.dataTransfer.files).filter(f => f.name.endsWith('.json') || f.name.endsWith('.csv'))
    this.addFiles(files)
  }

  addFiles(newFiles) {
    this.files = [...this.files, ...newFiles]
    this.updateFileList()
    this.updateSubmitButton()
  }

  removeFile(event) {
    const index = parseInt(event.currentTarget.dataset.index)
    this.files.splice(index, 1)
    this.updateFileList()
    this.updateSubmitButton()
  }

  updateFileList() {
    if (this.files.length === 0) {
      this.fileListTarget.classList.add("hidden")
      return
    }

    this.fileListTarget.classList.remove("hidden")
    this.fileListTarget.innerHTML = this.files.map((file, index) => `
      <div class="flex items-center justify-between p-3 bg-stone-100 rounded-lg">
        <span class="text-sm font-medium truncate">${file.name}</span>
        <button type="button" data-index="${index}" data-action="click->file-upload#removeFile" class="text-stone-400 hover:text-stone-600 transition-colors">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path>
          </svg>
        </button>
      </div>
    `).join('')

    // Update the actual file input
    const dataTransfer = new DataTransfer()
    this.files.forEach(file => dataTransfer.items.add(file))
    this.inputTarget.files = dataTransfer.files
  }

  updateSubmitButton() {
    this.submitTarget.disabled = this.files.length === 0
  }
}
