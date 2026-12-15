# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Select < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("select", "displays a list of options for the user to pick from, triggered by a button.") do
      preview do
        Components::Select(class: "w-full max-w-48") do |select|
          select.with_trigger(aria: { label: "fruit" }) { "select a fruit" }
          select.with_content do |menu|
            menu.group do
              menu.label { "fruits" }
              menu.blank_item
              %w[apple banana blueberry grapes pineapple].each do |fruit|
                menu.item(value: fruit) { fruit }
              end
            end
          end
        end
      end

      doc_section("usage") do
        snippet(<<~RUBY_EXAMPLE)
          Components::Select(name: "theme", value: "system") do |select|
            select.with_trigger(aria: { label: "theme" }) { "theme" }
            select.with_content do |menu|
              menu.group do
                menu.item(value: "light") { "light" }
                menu.item(value: "dark") { "dark" }
                menu.item(value: "system") { "system" }
              end
            end
          end
        RUBY_EXAMPLE
      end

      doc_section("composition") do
        snippet(<<~TREE)
          Components::Select
          ├── select.with_trigger
          └── select.with_content
              ├── menu.group
              │   ├── menu.label
              │   └── menu.item
              ├── menu.separator
              └── menu.group
        TREE
      end

      example("align item with trigger", "elements anchors the popup below the trigger. the selected item stays in list order.") do
        Components::Select(value: "banana", class: "w-full max-w-48") do |select|
          select.with_trigger(aria: { label: "fruit" }) { "select a fruit" }
          select.with_content(anchor: :bottom) do |menu|
            menu.group do
              %w[apple banana blueberry grapes pineapple].each do |fruit|
                menu.item(value: fruit) { fruit }
              end
            end
          end
        end
      end

      example("groups", "use labels and separators to organize options into groups.") do
        Components::Select(class: "w-full max-w-48") do |select|
          select.with_trigger(aria: { label: "produce" }) { "select a fruit" }
          select.with_content do |menu|
            menu.group do
              menu.label { "fruits" }
              %w[apple banana blueberry].each { |fruit| menu.item(value: fruit) { fruit } }
            end
            menu.separator
            menu.group do
              menu.label { "vegetables" }
              %w[carrot broccoli spinach].each { |veg| menu.item(value: veg) { veg } }
            end
          end
        end
      end

      example("scrollable", "a select with many items that scrolls.") do
        zones = {
          "north america" => {
            "est" => "eastern standard time",
            "cst" => "central standard time",
            "mst" => "mountain standard time",
            "pst" => "pacific standard time",
            "akst" => "alaska standard time",
            "hst" => "hawaii standard time",
          },
          "europe & africa" => {
            "gmt" => "greenwich mean time",
            "cet" => "central european time",
            "eet" => "eastern european time",
            "west" => "western european summer time",
            "cat" => "central africa time",
            "eat" => "east africa time",
          },
          "asia" => {
            "msk" => "moscow time",
            "ist" => "india standard time",
            "cst_china" => "china standard time",
            "jst" => "japan standard time",
            "kst" => "korea standard time",
            "ist_indonesia" => "indonesia central standard time",
          },
          "australia & pacific" => {
            "awst" => "australian western standard time",
            "acst" => "australian central standard time",
            "aest" => "australian eastern standard time",
            "nzst" => "new zealand standard time",
            "fjt" => "fiji time",
          },
          "south america" => {
            "art" => "argentina time",
            "bot" => "bolivia time",
            "brt" => "brasilia time",
            "clt" => "chile standard time",
          },
        }
        Components::Select(class: "w-full max-w-64") do |select|
          select.with_trigger(aria: { label: "timezone" }) { "select a timezone" }
          select.with_content do |menu|
            zones.each do |region, items|
              menu.group do
                menu.label { region }
                items.each { |value, name| menu.item(value:) { name } }
              end
            end
          end
        end
      end

      example("disabled") do
        Components::Select(disabled: true, class: "w-full max-w-48") do |select|
          select.with_trigger(aria: { label: "fruit" }) { "select a fruit" }
          select.with_content do |menu|
            menu.group do
              %w[apple banana blueberry grapes pineapple].each do |fruit|
                menu.item(value: fruit, disabled: fruit == "grapes") { fruit }
              end
            end
          end
        end
      end

      example("disabled option", "disable a single option while keeping the others available.") do
        Components::Select(value: "light", class: "w-full max-w-48") do |select|
          select.with_trigger(size: :sm, aria: { label: "theme" }) { "theme" }
          select.with_content do |menu|
            menu.group do
              menu.item(value: "light") do
                Icon("huge/sun-01")
                span { "light" }
              end
              menu.item(value: "system", disabled: true) { "system" }
              menu.item(value: "dark") do
                Icon("huge/moon-02")
                span { "dark" }
              end
            end
          end
        end
      end

      example("invalid", "set invalid on both the field and the select to show an error.") do
        Components::Field(invalid: true, class: "w-full max-w-48") do |field|
          field.label(for: "fruit") { "fruit" }
          Components::Select(invalid: true, class: "w-full") do |select|
            select.with_trigger(id: "fruit", aria: { describedby: "fruit-error" }) { "select a fruit" }
            select.with_content do |menu|
              menu.group do
                %w[apple banana blueberry].each { |fruit| menu.item(value: fruit) { fruit } }
              end
            end
          end
          field.error(id: "fruit-error") { "please select a fruit." }
        end
      end

      rtl_example do
        lang = example_language
        placeholder, fruits, vegetables, labels = {
          "ar" => [ "اختر فاكهة", "الفواكه", "الخضروات", [ "تفاح", "موز", "توت أزرق", "عنب", "أناناس", "جزر", "بروكلي", "سبانخ" ] ],
          "he" => [ "בחר פרי", "פירות", "ירקות", %w[תפוח בננה אוכמניה ענבים אננס גזר ברוקולי תרד] ],
          "en" => [ "select a fruit", "fruits", "vegetables", %w[apple banana blueberry grapes pineapple carrot broccoli spinach] ],
        }.fetch(lang)
        Components::Select(lang:, dir: lang == "en" ? "ltr" : "rtl", class: "w-32") do |select|
          select.with_trigger(aria: { label: placeholder }) { placeholder }
          select.with_content do |menu|
            menu.group do
              menu.label { fruits }
              %w[apple banana blueberry grapes pineapple].each_with_index do |value, i|
                menu.item(value:) { labels.fetch(i) }
              end
            end
            menu.separator
            menu.group do
              menu.label { vegetables }
              %w[carrot broccoli spinach].each_with_index do |value, i|
                menu.item(value:) { labels.fetch(i + 5) }
              end
            end
          end
        end
      end

      doc_section("api reference") do
        api_entry("Components::Select", "pass a name to submit the selected value with a form.", "value", "String or nil", "nil")
        api_entry("Components::Select", "disable the trigger or mark it invalid.", "disabled, invalid", "Boolean", "false, false")
        api_entry("with_trigger", "the block supplies the placeholder. sizes are :default and :sm.", "size", "Symbol", ":default")
        api_entry("with_content", "position the popup with a side and optional alignment, e.g. [ :bottom, :start ].", "anchor", "Symbol or Array", ":bottom")
        api_entry("with_content", "use :absolute or :fixed for positioning.", "anchor_strategy", "Symbol or nil", "nil")
        api_entry("item", "the block supplies the label shown in the popup and trigger.", "value", "String", "required")
        api_entry("item, blank_item", "skip an option during selection. blank_item restores the placeholder and submits an empty string.", "disabled", "Boolean", "false")
        api_entry("group, label, separator", "group related options, label them or separate groups.", "**attributes", "html attributes", "{}")
      end
    end
  end
end
