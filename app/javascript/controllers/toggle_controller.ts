import { Controller } from "@hotwired/stimulus";

import { setPressed } from "#helpers/toggle_helpers";

export default class ToggleController extends Controller<HTMLButtonElement> {
  // == Actions ==

  activate(): void {
    if (this.element.disabled) {
      return;
    }
    const pressed = this.element.ariaPressed !== "true";
    setPressed(this.element, pressed);
    this.dispatch("change", { detail: { pressed } });
  }
}
