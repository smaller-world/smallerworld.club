import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

import ToggleGroupController from "./toggle_group_controller";

const targets = {
  keyTypeInput: HTMLInputElement,
  recipientControls: HTMLElement,
};

export default class PostFormSharingKeyTypeDefaultsController extends Typed(
  Controller<HTMLElement>,
  { targets },
) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (!this.hasKeyTypeInputTarget) {
      throw new Error("Missing keyTypeInput target");
    }
  }

  // == Actions ==

  update(): void {
    const value = this.keyTypeInputTarget.checked
      ? this.#notifyByDefaultInput.checked
        ? "notify"
        : "shared"
      : "hidden";

    for (const recipient of this.recipientControlsTargets) {
      const controls = this.application.getControllerForElementAndIdentifier(
        recipient,
        "toggle-group",
      );
      if (controls instanceof ToggleGroupController) {
        const selection =
          value === "shared" &&
          recipient.hasAttribute("data-notification-delivered")
            ? "notify"
            : value;
        const canNotify = controls.inputTargets.some(
          (input) => input.value === "notify" && !input.disabled,
        );
        controls.select(
          selection === "notify" && !canNotify ? "shared" : selection,
        );
      }
    }
  }

  // == Helpers ==

  get #notifyByDefaultInput(): HTMLInputElement {
    const { form } = this.keyTypeInputTarget;
    if (!form) {
      throw new Error("Missing connected form on keyTypeInput");
    }
    const input = form.querySelector<HTMLInputElement>(
      'input[type="checkbox"][name="post[notify_by_default]"]',
    );
    if (!input) {
      throw new Error("Missing post[notify_by_default] input");
    }
    return input;
  }
}
