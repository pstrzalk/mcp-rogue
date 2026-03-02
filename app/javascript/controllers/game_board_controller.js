import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    lastAction: String,
    inCombat: Boolean,
    damageDealt: Number,
    damageReceived: Number,
    heroX: Number,
    heroY: Number
  }

  connect() {
    this.applyAnimations()
  }

  applyAnimations() {
    const action = this.lastActionValue

    // Screen shake on combat actions
    if (action === "attack" || action === "flee") {
      this.shakeBoard()
    }

    // Floating damage numbers
    if (this.damageDealtValue > 0) {
      this.showDamageNumber(this.damageDealtValue, "dealt")
    }
    if (this.damageReceivedValue > 0) {
      this.showDamageNumber(this.damageReceivedValue, "received")
      this.showHitFlash()
    }

    // Item pickup sparkle
    if (action === "pick_up") {
      this.showSparkle()
    }

    // Door opening flash
    if (action === "open_door") {
      this.showDoorFlash()
    }

    // Shrine healing effect
    if (action === "use_shrine") {
      this.showHealingEffect()
    }
  }

  shakeBoard() {
    const svg = this.element.querySelector("svg")
    if (!svg) return
    svg.style.animation = "screen-shake 0.4s ease-out"
    svg.addEventListener("animationend", () => {
      svg.style.animation = ""
    }, { once: true })
  }

  showDamageNumber(amount, type) {
    const svg = this.element.querySelector("svg")
    if (!svg) return

    const tileSize = 40
    const heroX = this.heroXValue * tileSize + tileSize / 2
    const heroY = this.heroYValue * tileSize

    const text = document.createElementNS("http://www.w3.org/2000/svg", "text")
    text.setAttribute("text-anchor", "middle")
    text.setAttribute("font-size", "16")
    text.setAttribute("font-weight", "bold")
    text.setAttribute("fill", type === "dealt" ? "#4ade80" : "#f87171")
    text.textContent = `-${amount}`
    text.style.animation = "float-up-fade 1.2s ease-out forwards"

    if (type === "received") {
      text.setAttribute("x", heroX + 15)
      text.setAttribute("y", heroY - 10)
    } else {
      text.setAttribute("x", heroX)
      text.setAttribute("y", heroY)
    }

    svg.appendChild(text)
    text.addEventListener("animationend", () => text.remove(), { once: true })
  }

  showHitFlash() {
    const svg = this.element.querySelector("svg")
    if (!svg) return

    const tileSize = 40
    const heroX = this.heroXValue * tileSize
    const heroY = this.heroYValue * tileSize

    const flash = document.createElementNS("http://www.w3.org/2000/svg", "rect")
    flash.setAttribute("x", heroX)
    flash.setAttribute("y", heroY)
    flash.setAttribute("width", tileSize)
    flash.setAttribute("height", tileSize)
    flash.setAttribute("fill", "#f87171")
    flash.setAttribute("rx", "4")
    flash.style.animation = "hit-flash 0.4s ease-out forwards"

    svg.appendChild(flash)
    flash.addEventListener("animationend", () => flash.remove(), { once: true })
  }

  showSparkle() {
    const svg = this.element.querySelector("svg")
    if (!svg) return

    const tileSize = 40
    const cx = this.heroXValue * tileSize + tileSize / 2
    const cy = this.heroYValue * tileSize + tileSize / 2

    for (let i = 0; i < 4; i++) {
      const circle = document.createElementNS("http://www.w3.org/2000/svg", "circle")
      circle.setAttribute("cx", cx + (Math.random() - 0.5) * 20)
      circle.setAttribute("cy", cy + (Math.random() - 0.5) * 20)
      circle.setAttribute("r", "3")
      circle.setAttribute("fill", "#fbbf24")
      circle.style.animation = `sparkle 0.6s ease-out ${i * 0.1}s forwards`

      svg.appendChild(circle)
      circle.addEventListener("animationend", () => circle.remove(), { once: true })
    }
  }

  showDoorFlash() {
    const svg = this.element.querySelector("svg")
    if (!svg) return

    const flash = document.createElementNS("http://www.w3.org/2000/svg", "rect")
    flash.setAttribute("x", "0")
    flash.setAttribute("y", "0")
    flash.setAttribute("width", "640")
    flash.setAttribute("height", "640")
    flash.setAttribute("fill", "#fbbf24")
    flash.style.animation = "door-flash 0.5s ease-out forwards"

    svg.appendChild(flash)
    flash.addEventListener("animationend", () => flash.remove(), { once: true })
  }

  showHealingEffect() {
    const svg = this.element.querySelector("svg")
    if (!svg) return

    const tileSize = 40
    const cx = this.heroXValue * tileSize + tileSize / 2
    const cy = this.heroYValue * tileSize + tileSize / 2

    const circle = document.createElementNS("http://www.w3.org/2000/svg", "circle")
    circle.setAttribute("cx", cx)
    circle.setAttribute("cy", cy)
    circle.setAttribute("r", "5")
    circle.setAttribute("fill", "#818cf8")
    circle.setAttribute("opacity", "0.8")
    circle.style.animation = "sparkle 1s ease-out forwards"

    svg.appendChild(circle)
    circle.addEventListener("animationend", () => circle.remove(), { once: true })
  }
}
