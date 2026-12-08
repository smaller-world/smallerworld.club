import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = { control: HTMLSpanElement, input: HTMLInputElement };

const values = {
  toggleable: Boolean,
  interceptEnter: { type: Boolean, default: true },
};

export default class CheckableProxyController extends Typed(
  Controller<HTMLSpanElement>,
  { targets, values },
) {
  #inputListeners?: AbortController;

  // == Lifecycle ==

  inputTargetConnected(input: HTMLInputElement): void {
    this.#inputListeners = new AbortController();
    const { signal } = this.#inputListeners;
    input.addEventListener("click", this.#handleInputClick, { signal });
    input.addEventListener("change", this.#handleInputChange, { signal });
    input.addEventListener("focus", this.#handleInputFocus, { signal });
    input.form?.addEventListener("reset", this.#handleFormReset, { signal });

    if (input.type === "radio") {
      input
        .getRootNode()
        .addEventListener("change", this.#handleRadioGroupChange, {
          capture: true,
          signal,
        });
    }

    if (this.toggleableValue) {
      for (const label of input.labels ?? []) {
        label.addEventListener("click", this.#handleLabelClick, { signal });
      }
    }

    this.#associateLabel(input);
    // Pick up native checked state, including values restored by the browser.
    this.#update();
  }

  inputTargetDisconnected(): void {
    this.#inputListeners?.abort();
  }

  // == Actions ==

  preventScroll(event: KeyboardEvent): void {
    if (event.target !== this.controlTarget || event.defaultPrevented) return;
    // Space activates on keyup, but scrolling must be prevented on keydown.
    event.preventDefault();
  }

  activate(event: KeyboardEvent): void {
    if (event.target !== this.controlTarget || event.defaultPrevented) {
      return;
    }
    const input = this.inputTarget;
    if (input.matches(":disabled")) {
      return;
    }
    event.preventDefault();

    // Reuse click actions so keyboard activation also honors toggleable radios.
    this.controlTarget.click();
  }

  submitOrActivate(event: KeyboardEvent): void {
    if (event.target !== this.controlTarget || event.defaultPrevented) {
      return;
    }
    event.preventDefault();

    const input = this.inputTarget;
    if (input.matches(":disabled") || event.repeat) {
      return;
    }

    if (this.interceptEnterValue) {
      // Clicking the default submitter preserves its handlers, name/value and form overrides.
      const submitter = Array.from(input.form?.elements ?? []).find(
        (element) =>
          (element instanceof HTMLButtonElement ||
            element instanceof HTMLInputElement) &&
          element.type === "submit",
      );
      if (submitter instanceof HTMLElement) submitter.click();
    } else {
      this.controlTarget.click();
    }
  }

  forwardClick(event: PointerEvent): void {
    const input = this.inputTarget;
    if (input.matches(":disabled") || input.readOnly) return;
    if (this.toggleableValue) {
      this.#toggleRadio();
      return;
    }

    const { shiftKey, ctrlKey, altKey, metaKey } = event;
    // Native activation toggles the input and emits its usual input/change events.
    input.dispatchEvent(
      new PointerEvent("click", {
        bubbles: false,
        cancelable: true,
        shiftKey,
        ctrlKey,
        altKey,
        metaKey,
      }),
    );
  }

  // == Helpers ==

  #update(): void {
    const input = this.inputTarget;
    this.controlTarget.setAttribute("aria-checked", String(input.checked));
    const disabled = input.matches(":disabled");
    // The visible span needs explicit disabled styling, semantics and tab order.
    this.controlTarget.toggleAttribute("data-disabled", disabled);
    if (disabled) {
      this.controlTarget.setAttribute("aria-disabled", "true");
    } else {
      this.controlTarget.removeAttribute("aria-disabled");
    }
    this.controlTarget.tabIndex = disabled ? -1 : 0;
    this.controlTarget.toggleAttribute("data-readonly", input.readOnly);
    if (input.readOnly) {
      this.controlTarget.setAttribute("aria-readonly", "true");
    } else {
      this.controlTarget.removeAttribute("aria-readonly");
    }
    if (input.required) {
      this.controlTarget.setAttribute("aria-required", "true");
    } else {
      this.controlTarget.removeAttribute("aria-required");
    }
    if (input.checked) {
      delete this.controlTarget.dataset.unchecked;
      this.controlTarget.dataset.checked = "";
    } else {
      delete this.controlTarget.dataset.checked;
      this.controlTarget.dataset.unchecked = "";
    }
  }

  #associateLabel(input: HTMLInputElement): void {
    // Native labels name the hidden input; link them to the proxy unless explicitly named.
    if (
      this.controlTarget.hasAttribute("aria-label") ||
      this.controlTarget.hasAttribute("aria-labelledby")
    ) {
      return;
    }

    const [label] = input.labels ?? [];
    if (label) {
      label.id ||= `${input.id || crypto.randomUUID()}_label`;
      this.controlTarget.setAttribute("aria-labelledby", label.id);
    }
  }

  #toggleRadio(): void {
    const input = this.inputTarget;
    if (input.matches(":disabled") || input.readOnly) return;

    input.checked = !input.checked;
    input.dispatchEvent(new Event("input"));
    input.dispatchEvent(new Event("change"));
  }

  #handleRadioGroupChange = (event: Event): void => {
    const radio = event.target;
    const input = this.inputTarget;
    // Only the newly checked radio emits change, including when it has no proxy.
    if (
      radio instanceof HTMLInputElement &&
      radio !== input &&
      radio.type === "radio" &&
      radio.checked &&
      radio.name !== "" &&
      radio.name === input.name &&
      radio.form === input.form
    ) {
      this.#update();
    }
  };

  #handleLabelClick = (event: MouseEvent): void => {
    if (event.defaultPrevented || event.target === this.inputTarget) return;

    event.preventDefault();
    this.#toggleRadio();
  };

  #handleInputFocus = (): void => {
    // The native input is `aria-hidden` and only exists for form
    // participation; redirect focus to the visible `[role]` element so that
    // focus never lands on (and is retained by) an aria-hidden element.
    // Mirrors Base UI's RadioRoot input `onFocus` behavior.
    this.controlTarget.focus();
  };

  #handleInputClick = (event: MouseEvent): void => {
    // Checkbox/radio readonly is not enforced by HTML; cancel native activation, including labels.
    const input = this.inputTarget;
    if (input.readOnly) {
      event.preventDefault();
    }
  };

  #handleInputChange = (): void => {
    this.#update();
  };

  #handleFormReset = (): void => {
    const input = this.inputTarget;
    // Reset restores checked after the reset event's handlers run.
    requestAnimationFrame(() => {
      if (this.hasInputTarget && this.inputTarget === input) this.#update();
    });
  };
}
