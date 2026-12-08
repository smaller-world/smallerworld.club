import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

import ToggleGroupController from "./toggle_group_controller";

const targets = { recipientControl: HTMLElement };

export default class PostFormSharingNotificationDefaultsController extends Typed(
  Controller<HTMLFormElement>,
  { targets },
) {
  // == Actions ==

  update(event: Event): void {
    const { target } = event;
    if (!(target instanceof HTMLInputElement)) {
      return;
    }

    const from = target.checked ? "shared" : "notify";
    const to = target.checked ? "notify" : "shared";

    for (const recipient of this.recipientControlTargets) {
      if (recipient.hasAttribute("data-notification-delivered")) continue;

      const controls = this.application.getControllerForElementAndIdentifier(
        recipient,
        "toggle-group",
      );
      if (
        controls instanceof ToggleGroupController &&
        controls.inputTargets.some(
          (input) => input.checked && input.value === from,
        )
      ) {
        const canNotify = controls.inputTargets.some(
          (input) => input.value === "notify" && !input.disabled,
        );
        controls.select(to === "notify" && !canNotify ? "shared" : to);
      }
    }
  }
}
