import { Controller } from "@hotwired/stimulus";
import type { TurboSubmitEndEvent } from "@hotwired/turbo";
import { Typed } from "stimulus-typescript";

const targets = {
  input: HTMLInputElement,
};

export default class DevicePushTokenFormController extends Typed(
  Controller<HTMLFormElement>,
  { targets },
) {
  // == Lifecycle ==

  connect(): void {
    super.connect();
    if (!this.hasInputTarget) {
      throw new Error("Missing input target");
    }
  }

  // == Actions ==

  resetTokenOnFailure({ detail }: TurboSubmitEndEvent): void {
    if (!detail.success) {
      this.resetToken();
    }
  }

  resetToken(): void {
    this.inputTarget.value = "";
  }

  setInputValueAndSubmit({ detail }: CustomEvent<{ token: string }>): void {
    const { token } = detail;
    const previousValue = this.inputTarget.value;
    this.inputTarget.value = token;
    if (token !== previousValue) {
      this.element.requestSubmit();
    }
  }
}
