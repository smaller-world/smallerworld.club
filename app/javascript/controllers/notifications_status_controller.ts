import { Controller } from "@hotwired/stimulus";
import type { TurboSubmitEndEvent } from "@hotwired/turbo";
import { Typed } from "stimulus-typescript";

const values = {
  pushTokenSaved: Boolean,
};

export default class NotificationsStatusController extends Typed(
  Controller<HTMLElement>,
  {
    values,
  },
) {
  // == Actions ==

  update() {
    const { notificationPermission } = this.element.dataset;
    const status =
      notificationPermission === "authorized" && this.pushTokenSavedValue
        ? "enabled"
        : "disabled";
    document.body.dataset.notifications = status;
  }

  markPushTokenSavedOnSuccess({ detail }: TurboSubmitEndEvent): void {
    if (detail.success) {
      this.markPushTokenSaved();
    }
  }

  markPushTokenSaved(): void {
    this.pushTokenSavedValue = true;
    this.update();
  }
}
