import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["entries"]

  connect() {
    this.scrollToBottom()
  }

  scrollToBottom() {
    const el = this.entriesTarget
    if (el) {
      el.scrollTop = el.scrollHeight
    }
  }
}
