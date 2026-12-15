import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  trigger: HTMLElement,
};

export default class SelectController extends Typed(
  Controller<HTMLElement & { value: string | null }>,
  {
    targets,
  },
) {
  // == Actions ==

  update(event: Event) {
    // Reflect the form value so Turbo can restore the selection from cached HTML.
    const { value } = this.element;
    if (value) {
      this.element.setAttribute("value", value);
    } else {
      this.element.removeAttribute("value");
    }
    this.element.toggleAttribute("data-placeholder", !value);
    this.triggerTarget.toggleAttribute("data-placeholder", !value);
    this.#refocusTriggerInDialog(event);
  }

  // == Helpers ==

  #refocusTriggerInDialog(event: Event): void {
    // Elements fires change before closing the listbox. Return focus now so
    // el-dialog's focusout handler doesn't move it to the dialog itself.
    if (
      event.target === this.element &&
      this.element.closest("el-dialog") &&
      this.element
        .querySelector("el-options:popover-open")
        ?.contains(this.element.ownerDocument.activeElement)
    ) {
      this.triggerTarget.focus({ preventScroll: true });
    }
  }
}
