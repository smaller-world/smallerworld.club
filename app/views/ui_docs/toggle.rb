# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Toggle < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("toggle", "a two-state button that can be either on or off.") do
      preview do
        Components::Toggle(size: :sm, variant: :outline, aria: { label: "bookmark" }) do
          Icon("huge/bookmark-02", class: "group-aria-pressed/toggle:fill-foreground")
          plain("bookmark")
        end
      end

      doc_section("usage", "call the toggle component in a phlex view and pass its label in the block.") do
        snippet('Components::Toggle() { "toggle" }')
        p { "press space or enter to toggle. pass a name to submit the checked value with a form." }
      end

      doc_section("forms", "bind a toggle to a boolean field with superform.") do
        snippet('form.Field(:bookmarked).toggle { "bookmark" }')
      end

      example("initially pressed", "use pressed: true to start the toggle on.") do
        Components::Toggle(pressed: true, variant: :outline) { "bookmark" }
      end

      example("outline", "use variant: :outline for an outline style.") do
        div(class: "flex flex-wrap items-center gap-2") do
          Components::Toggle(variant: :outline, aria: { label: "toggle italic" }) do
            Icon("huge/italic")
            plain("italic")
          end
          Components::Toggle(variant: :outline, aria: { label: "toggle bold" }) do
            Icon("huge/bold")
            plain("bold")
          end
        end
      end

      example("with text") do
        Components::Toggle(aria: { label: "toggle italic" }) do
          Icon("huge/italic")
          plain("italic")
        end
      end

      example("size", "use the size option to change the size of the toggle.") do
        div(class: "flex flex-wrap items-center gap-2") do
          Components::Toggle(variant: :outline, size: :sm, aria: { label: "toggle small" }) { "small" }
          Components::Toggle(variant: :outline, size: :default, aria: { label: "toggle default" }) { "default" }
          Components::Toggle(variant: :outline, size: :lg, aria: { label: "toggle large" }) { "large" }
        end
      end

      example("disabled") do
        div(class: "flex flex-wrap items-center gap-2") do
          Components::Toggle(disabled: true, aria: { label: "toggle disabled" }) { "disabled" }
          Components::Toggle(variant: :outline, disabled: true, aria: { label: "toggle disabled outline" }) { "disabled" }
        end
      end

      rtl_example do
        label = case example_language
        when "ar" then "إشارة مرجعية"
        when "he" then "סימנייה"
        else "bookmark"
        end
        Components::Toggle(
          size: :sm,
          variant: :outline,
          dir: example_language == "en" ? "ltr" : "rtl",
          lang: example_language,
          aria: { label: "toggle bookmark" },
        ) do
          Icon("huge/bookmark-02", class: "group-aria-pressed/toggle:fill-foreground")
          plain(label)
        end
      end

      doc_section("api reference") do
        api_entry("Components::Toggle", "sets the initial checked state.", "pressed", "Boolean", "false")
        api_entry("Components::Toggle", "prevents interaction.", "disabled", "Boolean", "false")
        api_entry("Components::Toggle", "sets aria-invalid on the button.", "invalid", "Boolean", "false")
        api_entry("Components::Toggle", "sets the visual style.", "variant", ":default | :outline", ":default")
        api_entry("Components::Toggle", "sets the size.", "size", ":sm | :default | :lg", ":default")
        api_entry("Components::Toggle", "names the backing checkbox for form submission.", "name", "string", "none")
        api_entry("Components::Toggle", "sets the submitted value when checked.", "value", "string", '"on"')
        api_entry("Components::Toggle", "passes extra attributes to the backing checkbox.", "input", "hash", "{}")
      end
    end
  end
end
