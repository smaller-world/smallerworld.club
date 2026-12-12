import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = { trigger: HTMLElement };

export default class AccordionController extends Typed(Controller, {
  targets,
}) {
  activate(event: MouseEvent): void {
    if (
      event.currentTarget instanceof HTMLElement &&
      this.isDisabled(event.currentTarget)
    ) {
      event.preventDefault();
    }
  }

  navigate(event: KeyboardEvent): void {
    if (
      !(event.currentTarget instanceof HTMLElement) ||
      event.altKey ||
      event.ctrlKey ||
      event.metaKey ||
      event.shiftKey
    ) {
      return;
    }

    const triggers = this.triggerTargets.filter(
      (trigger) => !this.isDisabled(trigger),
    );
    const index = triggers.indexOf(event.currentTarget);
    if (index === -1) return;

    const last = triggers.length - 1;
    let next: number;
    switch (event.key) {
      case "ArrowDown":
        next = index === last ? 0 : index + 1;
        break;
      case "ArrowUp":
        next = index === 0 ? last : index - 1;
        break;
      case "Home":
        next = 0;
        break;
      case "End":
        next = last;
        break;
      default:
        return;
    }

    event.preventDefault();
    triggers[next]?.focus();
  }

  private isDisabled(trigger: HTMLElement) {
    return trigger.getAttribute("aria-disabled") === "true";
  }
}
