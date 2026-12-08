# typed: strict
# frozen_string_literal: true

class Views::UiDocs::ToggleGroup < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("toggle group", "a set of buttons that can be turned on or off.") do
      preview do
        Components::ToggleGroup(variant: :outline, multiple: true, aria: { label: "text formatting" }) do |group|
          group.item(value: "bold", aria: { label: "bold" }) { Icon("huge/bold") }
          group.item(value: "italic", aria: { label: "italic" }) { Icon("huge/italic") }
          group.item(value: "underline", aria: { label: "underline" }) { Icon("huge/underline") }
        end
      end

      doc_section("usage", "tab into the group, use arrows to move, and press space or enter to toggle.") do
        snippet(<<~RUBY)
          Components::ToggleGroup(aria: { label: "view" }) do |group|
            group.item(value: "list") { "list" }
            group.item(value: "grid") { "grid" }
          end
        RUBY
      end

      doc_section("forms", "bind to a single value by default, or an array with multiple: true.") do
        snippet(<<~RUBY)
          form.Field(:view).toggles([["list", "list view"], ["grid", "grid view"]])
          form.Field(:formatting).toggles(%w[bold italic underline], multiple: true)
        RUBY
      end

      example("outline", "press the active option again to clear it.") do
        Components::ToggleGroup(variant: :outline, selected: "all", aria: { label: "call filter" }) do |group|
          group.item(value: "all") { "all" }
          group.item(value: "missed") { "missed" }
        end
      end

      example("size", "use size to set the size of each item.") do
        div(class: "flex flex-col gap-4") do
          positions = %w[top bottom left right]
          [ :sm, :default ].each do |size|
            Components::ToggleGroup(size:, variant: :outline, selected: "top", aria: { label: "position" }) do |group|
              positions.each do |position|
                group.item(value: position) { position }
              end
            end
          end
        end
      end

      example("spacing", "set spacing to 0 to join adjacent buttons.") do
        Components::ToggleGroup(size: :sm, variant: :outline, spacing: 0, selected: "top", aria: { label: "position" }) do |group|
          %w[top bottom left right].each do |position|
            group.item(value: position) { position }
          end
        end
      end

      example("vertical", "use the up and down arrows to move through a vertical group.") do
        Components::ToggleGroup(
          multiple: true,
          orientation: :vertical,
          spacing: 1,
          selected: %w[bold italic],
          aria: { label: "text formatting" },
        ) do |group|
          group.item(value: "bold", aria: { label: "bold" }) { Icon("huge/bold") }
          group.item(value: "italic", aria: { label: "italic" }) { Icon("huge/italic") }
          group.item(value: "underline", aria: { label: "underline" }) { Icon("huge/underline") }
        end
      end

      example("disabled") do
        Components::ToggleGroup(disabled: true, aria: { label: "text formatting" }) do |group|
          group.item(value: "bold", aria: { label: "bold" }) { Icon("huge/bold") }
          group.item(value: "italic", aria: { label: "italic" }) { Icon("huge/italic") }
          group.item(value: "underline", aria: { label: "underline" }) { Icon("huge/underline") }
        end
      end

      example("custom", "use a class to preview the font weight on each button.") do
        Components::ToggleGroup(variant: :outline, selected: "normal", aria: { label: "font weight" }) do |group|
          group.item(value: "light", class: "font-light") { "light" }
          group.item(value: "normal", class: "font-normal") { "normal" }
          group.item(value: "medium", class: "font-medium") { "medium" }
          group.item(value: "bold", class: "font-bold") { "bold" }
        end
      end

      rtl_example do
        lang = example_language
        group_label, list, grid, cards = case lang
        when "ar" then [ "طريقة العرض", "قائمة", "شبكة", "بطاقات" ]
        when "he" then [ "תצוגה", "רשימה", "רשת", "כרטיסים" ]
        else [ "view", "list", "grid", "cards" ]
        end
        Components::ToggleGroup(
          variant: :outline,
          spacing: 0,
          selected: "list",
          lang:,
          dir: (lang == "en" ? :ltr : :rtl),
          aria: { label: group_label },
        ) do |group|
          group.item(value: "list") { list }
          group.item(value: "grid") { grid }
          group.item(value: "cards") { cards }
        end
      end

      doc_section("api reference") do
        api_entry("Components::ToggleGroup", "allows more than one item to be pressed.", "multiple", "boolean", "false")
        api_entry("Components::ToggleGroup", "sets the initial selection.", "selected", "string | array of strings | nil", "nil")
        api_entry("Components::ToggleGroup", "disables the group.", "disabled", "boolean", "false")
        api_entry("Components::ToggleGroup", "sets the visual style of the items.", "variant", ":default | :outline", "nil")
        api_entry("Components::ToggleGroup", "sets the size of the items.", "size", ":sm | :default | :lg", "nil")
        api_entry("Components::ToggleGroup", "sets the gap between items.", "spacing", "integer", "2")
        api_entry("Components::ToggleGroup", "sets the layout and arrow keys.", "orientation", ":horizontal | :vertical", ":horizontal")
        api_entry("group.item", "sets the unique value of the item.", "value", "string", "required")
        api_entry("group.item", "sets the submitted name of the checkbox.", "name", "string", "nil")
        api_entry("group.item", "associates the checkbox with a form by id.", "form", "string", "nil")
        api_entry("group.item", "passes extra attributes such as stimulus targets to the checkbox.", "input", "hash", "{}")
      end
    end
  end
end
