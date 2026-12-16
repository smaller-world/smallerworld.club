import { Controller } from "@hotwired/stimulus";
import type { TurboSubmitEndEvent } from "@hotwired/turbo";
import { Typed } from "stimulus-typescript";
import { useDebounce } from "stimulus-use";

const targets = {
  savedTimestampLabel: HTMLElement,
};

const values = {
  worldId: String,
  restoring: Boolean,
};

export default class PostDraftController extends Typed(
  Controller<HTMLFormElement>,
  { targets, values },
) {
  #savedTimestampFlashTimeout?: number | null;

  // == Configuration ==

  static debounces = ["save"];

  // == Lifecycle ==

  initialize(): void {
    super.initialize();
    useDebounce(this);
  }

  connect(): void {
    super.connect();
    if (!this.hasSavedTimestampLabelTarget) {
      throw new Error("Missing savedTimestampLabel target");
    }
    if (!this.worldIdValue) {
      throw new Error("Missing worldId value");
    }
  }

  disconnect(): void {
    super.disconnect();
    if (this.#savedTimestampFlashTimeout) {
      clearTimeout(this.#savedTimestampFlashTimeout);
      this.#savedTimestampFlashTimeout = null;
    }
  }

  // == Actions ==

  save(): void {
    requestIdleCallback(() => {
      const value = this.#serializeFormData();
      localStorage.setItem(this.#localStorageKey, value);
      this.#updateSearchParams();
      this.#flashSavedTimestamp();
    });
  }

  restore(): void {
    const serializedDraft = localStorage.getItem(this.#localStorageKey);
    if (typeof serializedDraft !== "string") {
      return;
    }
    const draft = new URLSearchParams(serializedDraft);
    requestAnimationFrame(() => {
      const form = this.element;
      form.addEventListener(
        "formdata",
        ({ formData }) => {
          for (const key of draft.keys()) formData.delete(key);
          draft.forEach((value, key) => formData.append(key, value));
        },
        { once: true },
      );
      form.requestSubmit();
    });
  }

  // Clear the draft from local storage IF:
  // - Draft was not restored successfully
  // - Post was submitted successfully
  maybeClear(event: TurboSubmitEndEvent): void {
    const { success } = event.detail;
    if (
      (this.restoringValue && !success) ||
      (!this.restoringValue && success)
    ) {
      localStorage.removeItem(this.#localStorageKey);
    }
  }

  // == Helpers ==

  get #localStorageKey(): string {
    return `post_draft:${this.worldIdValue}`;
  }

  #serializeFormData(): string {
    const formData = new FormData(this.element);
    const searchParams = new URLSearchParams();
    formData.forEach((value, key) => {
      if (!key.startsWith("post")) {
        return;
      }
      if (typeof value === "string") {
        searchParams.append(key, value);
      }
    });
    return searchParams.toString();
  }

  #flashSavedTimestamp(): void {
    delete this.savedTimestampLabelTarget.dataset.fade;
    this.savedTimestampLabelTarget.textContent =
      this.#formatSavedTimestampLabel();
    if (this.#savedTimestampFlashTimeout) {
      clearTimeout(this.#savedTimestampFlashTimeout);
    }
    this.#savedTimestampFlashTimeout = setTimeout(() => {
      this.savedTimestampLabelTarget.dataset.fade = "true";
    }, 2000);
  }

  #formatSavedTimestampLabel(): string {
    const time = new Date().toLocaleTimeString([], {
      hour: "numeric",
      minute: "2-digit",
    });
    return `draft saved at ${time}`;
  }

  #updateSearchParams() {
    const url = new URL(location.href);
    url.searchParams.set("restore_draft", "1");
    history.replaceState(history.state, "", url.href);
  }
}
