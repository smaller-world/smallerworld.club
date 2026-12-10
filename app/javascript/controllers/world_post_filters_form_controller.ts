import { Controller } from "@hotwired/stimulus";

export default class WorldPostFiltersFormController extends Controller<HTMLFormElement> {
  // == Actions ==

  clear(event: Event): void {
    event.preventDefault();

    const checkedFilters =
      this.element.querySelectorAll<HTMLInputElement>("input:checked");
    for (const input of checkedFilters) {
      input.checked = false;
      input.dispatchEvent(new Event("change", { bubbles: true }));
    }

    this.updateSearchParamsAndSubmit();
  }

  updateSearchParamsAndSubmit(): void {
    const formData = new FormData(this.element);
    const url = new URL(location.href);
    const typeId = formData.get("type_id");
    if (typeId && typeof typeId === "string") {
      url.searchParams.set("post_type_id", typeId);
    } else {
      url.searchParams.delete("post_type_id");
    }
    url.searchParams.delete("only_favorited");
    if (formData.getAll("favorited").includes("1")) {
      url.searchParams.set("favorited", "1");
    } else {
      url.searchParams.delete("favorited");
    }
    history.pushState(null, "", url.href);
    this.element.requestSubmit();
  }
}
