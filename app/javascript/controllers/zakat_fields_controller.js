import { Controller } from "@hotwired/stimulus"

// Shows the Zakat fields that apply to the chosen purpose or category. Fields
// in a hidden section are disabled so they are not submitted.
export default class extends Controller {
  static targets = ["select", "section"]

  connect() {
    this.update()
  }

  update() {
    const value = this.selectTarget.value

    this.sectionTargets.forEach((section) => {
      const shown = section.dataset.showWhen.split(" ").includes(value)
      section.classList.toggle("hidden", !shown)
      section.querySelectorAll("input, select").forEach((field) => {
        field.disabled = !shown
      })
    })
  }
}
