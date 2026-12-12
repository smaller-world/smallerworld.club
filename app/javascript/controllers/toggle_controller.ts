import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = { button: HTMLButtonElement, input: HTMLInputElement };

export default class ToggleController extends Typed(Controller, { targets }) {
  // == Lifecycle ==

  connect(): void {
    this.#syncPressed();
  }

  // == Actions ==

  activate(): void {
    if (
      this.buttonTarget.matches(":disabled") ||
      this.inputTarget.matches(":disabled")
    ) {
      return;
    }

    // Activate the checkbox without sending a second click to the button's ancestors.
    this.inputTarget.dispatchEvent(
      new PointerEvent("click", { cancelable: true }),
    );
  }

  change(): void {
    this.#syncPressed();
    this.dispatch("change", {
      target: this.buttonTarget,
      detail: {
        pressed: this.inputTarget.checked,
      },
    });
  }

  reset(event: Event): void {
    if (event.target === this.inputTarget.form) {
      requestAnimationFrame(() => this.#syncPressed());
    }
  }

  // == Helpers ==

  #syncPressed(): void {
    this.buttonTarget.ariaPressed = String(this.inputTarget.checked);
  }
}
