import { Controller } from "@hotwired/stimulus";

export default class FontWeightPreviewController extends Controller<HTMLElement> {
  update(event: CustomEvent<{ values: string[] }>): void {
    const sample = this.element.querySelector("output");
    if (!sample) return;
    const weight = event.detail.values[0];
    sample.style.fontWeight = weight ?? "";
    sample.textContent = weight
      ? `font weight ${weight}`
      : "no weight selected";
  }
}
