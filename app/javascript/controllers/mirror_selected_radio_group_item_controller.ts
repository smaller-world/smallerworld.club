import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  item: HTMLElement,
  mirror: HTMLElement,
};

const values = {
  selector: String,
};

const radioSelector = 'input[type="radio"]';
const checkedRadioSelector = `${radioSelector}:checked`;

export default class MirrorSelectedRadioGroupItemController extends Typed(
  Controller<HTMLElement>,
  { targets, values },
) {
  // == Lifecycle ==

  initialize(): void {
    if (!this.hasItemTarget) {
      throw new Error("Missing item targets");
    }
    if (!this.hasMirrorTarget) {
      throw new Error("Missing mirror target");
    }
  }

  // == Action ==

  update(): void {
    const mirror = this.mirrorTarget;
    const item = this.itemTargets.find(
      (item) =>
        !mirror.contains(item) &&
        (item.matches(checkedRadioSelector) ||
          item.querySelector(checkedRadioSelector)),
    );
    if (!item) return;

    const selector = this.selectorValue;
    const source = (selector ? item.querySelector(selector) : null) ?? item;
    if (source instanceof HTMLTemplateElement) {
      mirror.replaceChildren(source.content.cloneNode(true));
      return;
    }

    const copy = source.cloneNode(true) as Element;

    // Keep the form's radio groups and label associations tied to the originals.
    const copiedRadios = [...copy.querySelectorAll(radioSelector)];
    if (copy.matches(radioSelector)) {
      copiedRadios.push(copy);
    }
    for (const radio of copiedRadios) {
      radio.removeAttribute("name");
      radio.removeAttribute("id");
    }

    mirror.replaceChildren(copy);
  }
}
