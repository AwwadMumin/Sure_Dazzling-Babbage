import { Controller } from "@hotwired/stimulus"

// Shows the Zakat fields that apply to the chosen purpose or category. Fields
// in a hidden section are disabled so they are not submitted.
//
// A section's `data-show-when` lists the values of the main select that show
// it. A value written `key:value` instead needs the select marked
// `data-zakat-key="key"` to hold that value as well, so one section can depend
// on two questions.
export default class extends Controller {
  static targets = ["select", "section"]

  connect() {
    this.update()
  }

  update() {
    const values = {}
    this.selectTargets.forEach((select) => {
      values[select.dataset.zakatKey || "main"] = select.value
    })

    this.sectionTargets.forEach((section) => {
      const conditions = section.dataset.showWhen.split(" ")
      const plain = conditions.filter((condition) => !condition.includes(":"))
      const keyed = conditions.filter((condition) => condition.includes(":"))
      const shown =
        (plain.length === 0 || plain.includes(values.main)) &&
        keyed.every((condition) => {
          const [key, value] = condition.split(":")
          return values[key] === value
        })

      section.classList.toggle("hidden", !shown)
      section.querySelectorAll("input, select").forEach((field) => {
        field.disabled = !shown
      })
    })
  }
}
