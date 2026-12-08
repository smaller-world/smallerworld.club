import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  userIdInput: HTMLInputElement,
  preview: HTMLParagraphElement,
};

const values = {
  savedUserIdsToNotify: Array,
  suppressed: Boolean,
};

const nameList = new Intl.ListFormat("en");

export default class PostFormNotificationsPreviewController extends Typed(
  Controller<HTMLDivElement>,
  { targets, values },
) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (!this.hasPreviewTarget) {
      throw new Error("Missing preview target");
    }
    this.update();
    this.element.hidden = false;
  }

  // == Actions ==

  update(): void {
    const selected = this.userIdInputTargets.filter(
      (input) => input.checked && !input.disabled,
    );
    if (this.hasSavedUserIdsToNotifyValue) {
      const saved = new Set(this.savedUserIdsToNotifyValue);
      if (
        this.suppressedValue ||
        (selected.length === saved.size &&
          selected.every((input) => saved.has(input.value)))
      ) {
        this.previewTarget.textContent = "no new notifications will be sent";
        return;
      }
    }

    const names = selected
      .filter((input) => !input.hasAttribute("data-already-notified"))
      .map((input) => {
        const { userName } = input.dataset;
        if (!userName) {
          throw new Error(`Missing user name for input: ${input.outerHTML}`);
        }
        return userName;
      });

    if (this.hasSavedUserIdsToNotifyValue) {
      this.previewTarget.textContent = names.length
        ? `${nameList.format(names)} will be notified when you save`
        : "no new notifications will be sent";
      return;
    }

    this.previewTarget.textContent = names.length
      ? `${nameList.format(names)} will receive notifications`
      : "no notifications will be sent";
  }
}
