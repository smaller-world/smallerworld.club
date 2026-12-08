import { Controller } from "@hotwired/stimulus";
import { Typed } from "stimulus-typescript";

const targets = {
  source: HTMLInputElement,
  mirror: HTMLInputElement,
};

interface Group {
  key: string;
  sources: Set<HTMLInputElement>;
  mirrors: Set<HTMLInputElement>;
}

export default class CheckboxMirrorController extends Typed(Controller, {
  targets,
}) {
  #groups = new Map<string, Group>();
  #groupsByInput = new WeakMap<HTMLInputElement, Group>();
  #mirroredEvents = new WeakSet<Event>();

  // == Lifecycle ==

  sourceTargetConnected(input: HTMLInputElement): void {
    this.#register(input, "sources");
  }

  sourceTargetDisconnected(input: HTMLInputElement): void {
    this.#unregister(input, "sources");
  }

  mirrorTargetConnected(input: HTMLInputElement): void {
    this.#register(input, "mirrors");
  }

  mirrorTargetDisconnected(input: HTMLInputElement): void {
    this.#unregister(input, "mirrors");
  }

  // == Actions ==

  sync(event: Event): void {
    if (this.#mirroredEvents.has(event)) return;

    const { target } = event;
    if (!(target instanceof HTMLInputElement)) return;

    const group = this.#groupsByInput.get(target);
    if (group) {
      const source = group.sources.has(target)
        ? target
        : group.sources.values().next().value;
      if (source) {
        if (target !== source) {
          this.#copyChecked(target, source);
        }
        this.#updateMirrors(source, group);
      }
    }
  }

  // == Helpers ==

  #register(input: HTMLInputElement, role: "sources" | "mirrors"): void {
    // shortcut: match attributes are read on target connection, reindex if Turbo starts changing them in place.
    const key = JSON.stringify([
      input.dataset.checkboxMirrorName ?? input.name,
      input.dataset.checkboxMirrorValue ?? input.value,
    ]);
    let group = this.#groups.get(key);
    if (!group) {
      group = {
        key,
        sources: new Set(),
        mirrors: new Set(),
      };
      this.#groups.set(key, group);
    }

    group[role].add(input);
    this.#groupsByInput.set(input, group);
  }

  #unregister(input: HTMLInputElement, role: "sources" | "mirrors"): void {
    const group = this.#groupsByInput.get(input);
    if (group) {
      group[role].delete(input);
      if (!group.sources.has(input) && !group.mirrors.has(input)) {
        this.#groupsByInput.delete(input);
      }
      if (group.sources.size === 0 && group.mirrors.size === 0) {
        this.#groups.delete(group.key);
      }
    }
  }

  #updateMirrors(source: HTMLInputElement, group: Group): void {
    for (const mirror of group.mirrors) {
      this.#copyChecked(source, mirror);
    }
  }

  #copyChecked(input: HTMLInputElement, counterpart: HTMLInputElement): void {
    if (counterpart.checked !== input.checked) {
      counterpart.checked = input.checked;
      const event = new Event("change", { bubbles: true });
      this.#mirroredEvents.add(event);
      counterpart.dispatchEvent(event);
    }
  }
}
