import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

import ToggleGroupController from "./toggle_group_controller";

const targets = {
  recipientControls: HTMLElement,
  keyTypeInput: HTMLInputElement,
  hiddenFromUserIdInput: HTMLInputElement,
  visibleToUserIdInput: HTMLInputElement,
  userIdToNotifyInput: HTMLInputElement,
};

export default class PostFormRecipientControlsController extends Typed(
  Controller<HTMLFormElement>,
  { targets },
) {
  // == Actions ==

  updateNotificationEligibility(event: Event): void {
    const select = event.currentTarget;
    if (!(select instanceof HTMLElement) || !("value" in select)) {
      return;
    }

    const postTypeId = select.value;
    if (typeof postTypeId !== "string") {
      return;
    }

    for (const recipient of this.recipientControlsTargets) {
      const controls = this.application.getControllerForElementAndIdentifier(
        recipient,
        "toggle-group",
      );
      if (!(controls instanceof ToggleGroupController)) {
        continue;
      }

      const mutedPostTypeIdsValue =
        recipient.dataset.postFormRecipientControlsMutedPostTypeIds;
      const mutedPostTypeIds: string[] = mutedPostTypeIdsValue
        ? JSON.parse(mutedPostTypeIdsValue)
        : [];
      const muted = mutedPostTypeIds.includes(postTypeId);
      if (recipient.hasAttribute("data-notification-delivered")) {
        const notificationInput = this.userIdToNotifyInputTargets.find(
          (input) =>
            input.value ===
            recipient.dataset.postFormRecipientControlsRecipientId,
        );
        if (notificationInput && notificationInput.disabled !== muted) {
          notificationInput.disabled = muted;
          notificationInput.dispatchEvent(new Event("change"));
        }
        continue;
      }
      if (
        muted &&
        controls.inputTargets.some(
          (input) => input.value === "notify" && input.checked,
        )
      ) {
        controls.select("shared");
      }
      controls.setItemDisabled("notify", muted);
    }
  }

  sync(event: CustomEvent<{ values: string[] }>): void {
    const controls = event.currentTarget;
    if (
      !(controls instanceof HTMLElement) ||
      event.target !== controls ||
      !this.recipientControlsTargets.includes(controls)
    ) {
      return;
    }

    const {
      postFormRecipientControlsRecipientId: recipientId,
      postFormRecipientControlsKeyTypeId: keyTypeId,
    } = controls.dataset;
    const keyTypeInput = this.keyTypeInputTargets.find(
      (input) => input.value === keyTypeId,
    );
    const [selection] = event.detail.values;
    if (!recipientId || !keyTypeInput || !selection) {
      return;
    }

    const hidden = selection === "hidden";
    this.#setChecked(
      this.hiddenFromUserIdInputTargets,
      recipientId,
      hidden && keyTypeInput.checked,
    );
    this.#setChecked(
      this.visibleToUserIdInputTargets,
      recipientId,
      !hidden && !keyTypeInput.checked,
    );
    this.#setChecked(
      this.userIdToNotifyInputTargets,
      recipientId,
      selection === "notify" &&
        this.#canSelectNotification(controls, recipientId),
    );
  }

  // == Helpers ==

  #canSelectNotification(controls: HTMLElement, recipientId: string): boolean {
    return (
      !controls.hasAttribute("data-notification-delivered") ||
      this.userIdToNotifyInputTargets.some(
        (input) => input.value === recipientId && input.defaultChecked,
      )
    );
  }

  #setChecked(
    inputs: HTMLInputElement[],
    recipientId: string,
    checked: boolean,
  ): void {
    const input = inputs.find((input) => input.value === recipientId);
    if (input && input.checked !== checked) {
      input.checked = checked;
      input.dispatchEvent(new Event("change"));
    }
  }
}
