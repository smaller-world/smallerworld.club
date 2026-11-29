import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  target: HTMLElement,
};

export default class ForwardEventController extends Typed(
  Controller<HTMLElement>,
  { targets },
) {
  // == Lifecycle ==

  initialize(): void {
    if (!this.hasTargetTarget) {
      throw new Error("Missing target");
    }
  }

  // == Actions ==

  forward(event: Event): void {
    this.targetTarget.dispatchEvent(event);
  }
}
