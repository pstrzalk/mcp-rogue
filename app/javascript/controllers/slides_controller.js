import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "image"]

  connect() {
    this.currentSlide = null
    this.totalSlides = parseInt(this.element.dataset.slidesTotal) || 9
  }

  keydown(event) {
    const key = event.key

    if (key >= "1" && key <= "9") {
      event.preventDefault()
      this.showSlide(parseInt(key))
    } else if (key === "0") {
      event.preventDefault()
      this.hideSlides()
    } else if (key === "m" && this.currentSlide !== null) {
      event.preventDefault()
      this.nextSlide()
    } else if (key === "n" && this.currentSlide !== null) {
      event.preventDefault()
      this.prevSlide()
    }
  }

  showSlide(number) {
    if (number > this.totalSlides) return

    this.currentSlide = number
    const src = `/slides/slide-${String(number).padStart(3, "0")}.webp`
    this.imageTarget.src = src
    this.overlayTarget.classList.remove("hidden")

    if (number == 8) {
      this.overlayTarget.classList.remove("bg-black")
    } else {
      this.overlayTarget.classList.add("bg-black")
    }

  }

  hideSlides() {
    this.currentSlide = null
    this.overlayTarget.classList.add("hidden")
    this.imageTarget.src = ""
  }

  nextSlide() {
    if (this.currentSlide < this.totalSlides) {
      this.showSlide(this.currentSlide + 1)
    }
  }

  prevSlide() {
    if (this.currentSlide > 1) {
      this.showSlide(this.currentSlide - 1)
    }
  }
}
