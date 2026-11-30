import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

import { setPressed } from "#helpers/toggle_helpers";

const targets = { item: HTMLButtonElement };

export default class ToggleGroupController extends Typed(
  Controller<HTMLElement>,
  { targets },
) {
  // == Lifecycle ==

  itemTargetConnected(): void {
    this.reconcile();
  }

  itemTargetDisconnected(): void {
    this.reconcile();
  }

  // == Actions ==

  reconcile(): void {
    const enabled = this.itemTargets.filter((item) => !item.disabled);
    this.#setTabStop(
      enabled.find((item) => item === document.activeElement) ??
        enabled.find((item) => item.tabIndex === 0) ??
        enabled[0],
    );
  }

  trackFocus(event: FocusEvent): void {
    const item = this.#eventItem(event);
    if (item) this.#setTabStop(item);
  }

  activate(event: MouseEvent): void {
    const item = this.#eventItem(event);
    if (!item) return;
    const pressed = item.ariaPressed !== "true";
    if (!this.element.hasAttribute("data-multiple") && pressed) {
      for (const other of this.itemTargets) {
        if (other.ariaPressed === "true") {
          setPressed(other, false);
        }
      }
    }
    setPressed(item, pressed);
    this.#setTabStop(item);
    const values = this.itemTargets
      .filter((target) => target.ariaPressed === "true")
      .map((target) => target.value);
    this.dispatch("change", { detail: { values } });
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
    const enabled = this.itemTargets.filter((target) => !target.disabled);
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

  #eventItem(event: Event): HTMLButtonElement | undefined {
    const button =
      event.target instanceof Element && event.target.closest("button");
    return this.itemTargets.find((item) => item === button && !item.disabled);
  }

  #setTabStop(active?: HTMLButtonElement): void {
    for (const item of this.itemTargets) {
      item.tabIndex = item === active ? 0 : -1;
    }
  }
}
