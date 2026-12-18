import { Controller } from "@hotwired/stimulus";

export default class FormDirtyController extends Controller<HTMLFormElement> {
  #initialValues!: FormData;

  // == Lifecycle ==

  connect(): void {
    this.#initialValues = new FormData(this.element);
    this.element.removeAttribute("data-dirty");
  }

  // == Actions ==

  update(): void {
    const current = new FormData(this.element);
    const dirty = Array.from(this.#trackedNames).some((name) =>
      this.#hasChanged(name, current),
    );
    this.element.toggleAttribute("data-dirty", dirty);
  }

  reset(): void {
    // Read the values after the browser has reset the inputs.
    queueMicrotask(() => {
      this.update();
    });
  }

  // == Helpers ==

  get #trackedNames(): Set<string> {
    const names = new Set<string>();
    for (const field of this.element.querySelectorAll("[data-track-dirty]")) {
      const explicitName = field.getAttribute("data-track-dirty");
      const name =
        explicitName === "" ? field.getAttribute("name") : explicitName;
      if (name) names.add(name);
    }
    return names;
  }

  #hasChanged(name: string, current: FormData): boolean {
    const initialValues = this.#initialValues.getAll(name);
    const currentValues = current.getAll(name);
    return (
      initialValues.length !== currentValues.length ||
      initialValues.some((value, index) => value !== currentValues[index])
    );
  }
}
