import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  menu: HTMLElement,
};

export default class DropdownMenuController extends Typed(
  Controller<HTMLElement>,
  { targets },
) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (!this.hasMenuTarget) {
      throw new Error("Missing menu target");
    }
  }

  // == Actions ==

  preventAutoClose(event: Event): void {
    event.stopImmediatePropagation();
  }

  close(): void {
    if (this.menuTarget.hasAttribute("open")) {
      this.menuTarget.hidePopover();
    }
  }

  closeImmediately(): void {
    const { style } = this.menuTarget;
    const prevTransition = style.transition;
    this.close();

    // Flush styles so the browser processes the instant close before resetting
    // eslint-disable-next-line @typescript-eslint/no-unused-expressions
    getComputedStyle(this.menuTarget).display;
    style.transition = prevTransition;
  }
}
