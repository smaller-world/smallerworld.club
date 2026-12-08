import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  item: HTMLButtonElement,
  input: HTMLInputElement,
};

export default class ToggleGroupController extends Typed(
  Controller<HTMLElement>,
  { targets },
) {
  // == Lifecycle ==

  inputTargetConnected(): void {
    this.reconcile();
  }

  inputTargetDisconnected(): void {
    this.reconcile();
  }

  // == Actions ==

  select(value: string): void {
    const inputs = this.inputTargets;
    if (
      this.#requiredSingle &&
      !inputs.some((input) => input.value === value)
    ) {
      return;
    }

    for (const input of inputs) {
      input.checked = input.value === value;
    }
    this.dispatch("change", {
      detail: {
        values: this.#syncSelection(),
      },
    });
  }

  setItemDisabled(value: string, disabled: boolean): void {
    const input = this.inputTargets.find((input) => input.value === value);
    const item = input?.previousElementSibling;
    if (!input || !(item instanceof HTMLButtonElement)) return;

    input.disabled = disabled;
    item.disabled = disabled;
    item.toggleAttribute("data-disabled", disabled);
    item.ariaDisabled = String(disabled);
    this.reconcile();
  }

  reconcile(): void {
    this.#syncSelection();
    const enabled = this.#enabledItems;
    this.#setTabStop(
      enabled.find((item) => item === document.activeElement) ??
        enabled.find((item) => item.tabIndex === 0) ??
        enabled[0],
    );
  }

  trackFocus(event: FocusEvent): void {
    const item = this.#eventItem(event);
    if (item) {
      this.#setTabStop(item);
    }
  }

  activate(event: MouseEvent): void {
    const item = this.#eventItem(event);
    const input = item?.nextElementSibling;
    if (
      item &&
      input instanceof HTMLInputElement &&
      !input.matches(":disabled")
    ) {
      this.#setTabStop(item);
      if (this.#requiredSingle && input.checked) return;

      // Keep the checkbox activation from bubbling as a second item click.
      const clickEvent = new PointerEvent("click", { cancelable: true });
      input.dispatchEvent(clickEvent);
    }
  }

  update(event: Event): void {
    const input = event.target;
    if (!(input instanceof HTMLInputElement)) return;

    const values = this.#syncSelection(input);
    if (event.type === "change") {
      this.dispatch("change", { detail: { values } });
    }
  }

  reset(event: Event): void {
    if (this.inputTargets.some((input) => input.form === event.target)) {
      requestAnimationFrame(() => this.reconcile());
    }
  }

  navigate(event: KeyboardEvent): void {
    const item = this.#eventItem(event);
    if (
      !item ||
      event.altKey ||
      event.ctrlKey ||
      event.metaKey ||
      event.shiftKey
    ) {
      return;
    }
    const enabled = this.#enabledItems;
    const vertical = this.element.dataset.orientation === "vertical";
    const rtl = getComputedStyle(this.element).direction === "rtl";
    let index = enabled.indexOf(item);
    switch (event.key) {
      case "Home":
        index = 0;
        break;
      case "End":
        index = enabled.length - 1;
        break;
      case "ArrowLeft":
      case "ArrowRight":
        if (vertical) return;
        index += (event.key === "ArrowRight") !== rtl ? 1 : -1;
        break;
      case "ArrowUp":
      case "ArrowDown":
        if (!vertical) return;
        index += event.key === "ArrowDown" ? 1 : -1;
        break;
      default:
        return;
    }
    event.preventDefault();
    enabled[(index + enabled.length) % enabled.length]?.focus();
  }

  // == Helpers ==

  get #requiredSingle(): boolean {
    return (
      this.element.hasAttribute("data-required") &&
      !this.element.hasAttribute("data-multiple")
    );
  }

  get #enabledItems(): HTMLButtonElement[] {
    return this.itemTargets.filter((item) => !item.matches(":disabled"));
  }

  #syncSelection(changed?: HTMLInputElement): string[] {
    const inputs = this.inputTargets;
    if (!this.element.hasAttribute("data-multiple")) {
      const selected = changed?.checked
        ? changed
        : inputs.find((input) => input.checked);
      for (const input of inputs) {
        if (input.checked && input !== selected) input.checked = false;
      }
    }

    const values: string[] = [];
    for (const input of inputs) {
      const item = input.previousElementSibling;
      if (item instanceof HTMLButtonElement) {
        item.ariaPressed = String(input.checked);
        item.toggleAttribute("data-pressed", input.checked);
      }
      if (input.checked) {
        values.push(input.value);
      }
    }
    return values;
  }

  #eventItem(event: Event): HTMLButtonElement | undefined {
    const button =
      event.target instanceof Element && event.target.closest("button");
    return this.#enabledItems.find((item) => item === button);
  }

  #setTabStop(active?: HTMLButtonElement): void {
    for (const item of this.itemTargets) {
      item.tabIndex = item === active ? 0 : -1;
    }
  }
}
