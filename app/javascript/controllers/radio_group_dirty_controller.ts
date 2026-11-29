import { Controller } from "@hotwired/stimulus";

import { addAction } from "#helpers/stimulus_helpers";

export default class RadioGroupDirtyController extends Controller<HTMLDivElement> {
  #initialValue: string | null | undefined;

  // == Lifecycle ==

  connect(): void {
    this.#initialValue = this.#selectedValue;
    this.update();
    addAction(this, "change", "update");
    this.#form?.addEventListener("reset", this.#handleFormReset);
  }

  disconnect(): void {
    this.#form?.removeEventListener("reset", this.#handleFormReset);
  }

  // == Actions ==

  update(): void {
    if (this.#selectedValue !== this.#initialValue) {
      this.element.dataset.dirty = "";
      this.dispatch("dirty");
    } else {
      delete this.element.dataset.dirty;
      this.dispatch("clean");
    }
  }

  // == Helpers ==

  get #form(): HTMLFormElement | null | undefined {
    return this.element.querySelector<HTMLInputElement>('input[type="radio"]')
      ?.form;
  }

  get #selectedValue(): string | null | undefined {
    return this.element.querySelector<HTMLInputElement>(
      'input[type="radio"]:checked',
    )?.value;
  }

  #handleFormReset = (): void => {
    // Read the selection after the browser has reset the inputs.
    queueMicrotask(() => {
      this.update();
    });
  };
}
