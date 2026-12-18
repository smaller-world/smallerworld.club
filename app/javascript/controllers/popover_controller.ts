import { Controller } from "@hotwired/stimulus";

export default class PopoverController extends Controller<HTMLElement> {
  // == Actions ==

  preventAutoClose(event: Event): void {
    event.stopImmediatePropagation();
  }

  close(): void {
    this.element.hidePopover();
  }

  closeImmediately(): void {
    const { style } = this.element;
    const prevTransition = style.transition;
    this.close();

    // Flush styles so the browser processes the instant close before resetting
    // eslint-disable-next-line @typescript-eslint/no-unused-expressions
    getComputedStyle(this.element).display;

    style.transition = prevTransition;
  }
}
