import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const storageKey = "worlds-entrance-played";

export default class WorldsEntranceController extends Typed(Controller, {
  targets: { item: HTMLElement },
}) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (
      !this.hasItemTarget ||
      document.documentElement.hasAttribute("data-turbo-preview") ||
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      return;
    }

    try {
      if (sessionStorage.getItem(storageKey)) {
        return;
      }
      sessionStorage.setItem(storageKey, "true");
    } catch {
      return;
    }

    for (const item of this.itemTargets) {
      item.classList.add("hidden");
    }

    // Wait for the individual transition controllers to connect.
    queueMicrotask(() => {
      this.dispatch("start");
    });
  }

  disconnect(): void {
    this.finish();
    super.disconnect();
  }

  // == Actions ==

  finish(): void {
    this.element.removeAttribute("data-worlds-entrance");
    for (const item of this.itemTargets) {
      item.classList.remove("hidden");
    }
  }
}
