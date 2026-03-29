import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "frame", "statusFilter", "typeFilter"]
  static values = { url: String }

  connect() {
    this.timeout = null
  }

  search() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => {
      const params = new URLSearchParams({ q: this.inputTarget.value })
      if (this.statusFilterTarget.value) params.set("status", this.statusFilterTarget.value)
      if (this.typeFilterTarget.value)   params.set("document_type", this.typeFilterTarget.value)
      this.frameTarget.src = `${this.urlValue}?${params}`
    }, 300)
  }
}
