import { Controller } from "@hotwired/stimulus"

const KEY_TO_DIRECTION = {
  ArrowUp: "north",
  ArrowDown: "south",
  ArrowLeft: "west",
  ArrowRight: "east"
}

export default class extends Controller {
  connect() {
    this.handleKeydown = this.handleKeydown.bind(this)
    document.addEventListener("keydown", this.handleKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.handleKeydown)
  }

  handleKeydown(event) {
    const direction = KEY_TO_DIRECTION[event.key]
    if (!direction) return

    event.preventDefault()

    if (this.moving) return
    this.moving = true

    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content

    fetch("/game/move", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": csrfToken
      },
      body: JSON.stringify({ direction })
    }).finally(() => {
      this.moving = false
    })
  }
}
