import { Controller } from "@hotwired/stimulus";
import type { TurboSubmitEndEvent } from "@hotwired/turbo";
import { confetti } from "@tsparticles/confetti/lazy";
import { Typed } from "stimulus-typescript";

import { particlePositionFor } from "#helpers/particles_helpers";
import { addAction, removeAction } from "#helpers/stimulus_helpers";

const targets = {
  position: HTMLElement,
  input: HTMLInputElement,
};

const values = {
  emoji: String,
  canvasId: String,
  launchOnceAfterTurboLoad: Boolean,
};

export default class ConfettiController extends Typed(Controller<HTMLElement>, {
  targets,
  values,
}) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (this.launchOnceAfterTurboLoadValue) {
      addAction(this, "turbo:load@document", "launchOnceAfterTurboLoad");
    }
    if (!this.canvasIdValue) {
      throw new Error("Missing canvasId value");
    }
  }

  // == Actions ==

  launch(): void {
    void confetti(this.canvasIdValue, {
      position: particlePositionFor(
        this.hasPositionTarget ? this.positionTarget : this.element,
      ),
      angle: 180,
      spread: 200,
      ticks: 400,
      gravity: 1,
      startVelocity: 18,
      count: 40,
      scalar: 2.2,
      shapes: ["emoji"],
      shapeOptions: {
        emoji: {
          value: this.hasInputTarget ? this.inputTarget.value : this.emojiValue,
        },
      },
    });
  }

  launchAfterSuccessfulSubmit(event: TurboSubmitEndEvent): void {
    if (event instanceof CustomEvent && event.type == "turbo:submit-end") {
      const { detail } = event as CustomEvent<{ success: boolean }>;
      if (detail.success) {
        this.launch();
      }
    }
  }

  launchOnceAfterTurboLoad(): void {
    this.launchOnceAfterTurboLoadValue = false;
    removeAction(this, "turbo:load@document", "launchOnceAfterTurboLoad");
    this.launch();
  }
}
