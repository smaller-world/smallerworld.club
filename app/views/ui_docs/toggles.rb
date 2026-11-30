# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Toggles < Views::Base
  sig { override.void }
  def view_template
    Components::AppLayout(page_title: [ "ui", "toggles" ]) do |layout|
      layout.page_container do
        div(class: "mx-auto w-full max-w-2xl space-y-10 py-8") do
          a(href: ui_docs_path, class: "inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground") do
            Icon("huge/arrow-left-01", class: "size-5")
            plain("components")
          end

          header(class: "space-y-1") do
            h1(class: "text-3xl font-bold tracking-tight") { "toggle group" }
            p(class: "text-muted-foreground") { "a set of buttons for choosing one or more options." }
          end

          preview { layout_group }

          section(class: "space-y-4") do
            h2(class: "text-xl font-semibold tracking-tight") { "usage" }
            p do
              "use group.item for each member and give it a unique string value. " \
                "selected sets the initial choice. press that choice again to clear it."
            end
            snippet(<<~RUBY)
              Components::ToggleGroup(selected: "list", aria: { label: "layout" }) do |group|
                group.item(value: "list") { "list" }
                group.item(value: "grid") { "grid" }
                group.item(value: "cards") { "cards" }
              end
            RUBY
            p(class: "text-sm text-muted-foreground") do
              "tab into the group, then use the arrow keys to move between items. " \
                "space or enter changes the selection. tab again to leave the group."
            end
          end

          section(class: "space-y-6") do
            h2(class: "text-xl font-semibold tracking-tight") { "examples" }

            example(
              "standalone toggle",
              "use a toggle on its own for an independent on/off choice. give an icon-only toggle an accessible name.",
            ) do
              Components::Toggle(aria: { label: "star" }) { Icon("huge/star") }
              Components::Toggle(variant: :outline, pressed: true) do
                Icon("huge/star", data: { icon: :inline_start })
                plain("star")
              end
              Components::Toggle(disabled: true) { "disabled" }
            end

            snippet(<<~RUBY)
              Components::Toggle(aria: { label: "star" }) { Icon("huge/star") }
            RUBY

            example("sizes", "set size to :sm, :default, or :lg on a toggle or a group.") do
              [ :sm, :default, :lg ].each do |size|
                Components::Toggle(size:, variant: :outline) { size.to_s }
              end
            end

            example(
              "outline and spacing",
              "set variant to :outline for a border. the default spacing is 2. use 0 to join the edges.",
            ) do
              layout_group(variant: :outline)
              layout_group(variant: :outline, spacing: 0)
            end

            example(
              "right to left",
              "set dir on the container. the connected edges and horizontal arrow keys follow the reading direction.",
            ) do
              div(dir: :rtl, class: "space-y-3") do
                Components::Toggle(variant: :outline) do
                  Icon("huge/star", data: { icon: :inline_start })
                  plain("star")
                end
                layout_group(spacing: 0, variant: :outline)
              end
            end

            example(
              "multiple selection",
              "pass multiple: true and an array of selected values. each button toggles independently.",
            ) do
              Components::ToggleGroup(multiple: true, selected: %w[bold italic], aria: { label: "formatting" }) do |group|
                %w[bold italic underline].each { |value| group.item(value:) { value } }
              end
            end

            snippet(<<~RUBY)
              Components::ToggleGroup(multiple: true, selected: %w[bold italic], aria: { label: "formatting" }) do |group|
                %w[bold italic underline].each { |value| group.item(value:) { value } }
              end
            RUBY

            example(
              "vertical",
              "set orientation to :vertical to stack the items. use the up and down arrows to move through them.",
            ) do
              layout_group(orientation: :vertical, spacing: 0, size: :lg, variant: :outline)
            end

            example(
              "disabled",
              "pass disabled: true to one item or to the whole group. arrow navigation skips disabled items.",
            ) do
              layout_group(cards_disabled: true)
              layout_group(disabled: true)
            end

            example(
              "custom font weight",
              "listen for toggle-group:change and read event.detail.values to update a preview.",
            ) do
              div(class: "space-y-2", data: { controller: "font-weight-preview",
                                              action: "toggle-group:change->font-weight-preview#update" }) do
                Components::ToggleGroup(selected: "400", size: :sm, aria: { label: "font weight" }) do |group|
                  { "light" => "300", "normal" => "400", "medium" => "500", "bold" => "700" }.each do |label, weight|
                    group.item(value: weight, style: "font-weight: #{weight}") { label }
                  end
                end
                output { "font weight 400" }
              end
            end
          end
        end
      end
    end
  end

  private

  sig { params(cards_disabled: T::Boolean, attributes: T.untyped).void }
  def layout_group(cards_disabled: false, **attributes)
    Components::ToggleGroup(selected: "list", aria: { label: "layout" }, **attributes) do |group|
      group.item(value: "list") { "list" }
      group.item(value: "grid") { "grid" }
      group.item(value: "cards", disabled: cards_disabled || attributes[:disabled] == true) { "cards" }
    end
  end

  sig { params(title: String, description: String, content: T.proc.void).void }
  def example(title, description, &content)
    section(class: "space-y-3") do
      h3(class: "font-semibold") { title }
      p(class: "text-sm text-muted-foreground") { description }
      preview(&content)
    end
  end

  sig { params(content: T.proc.void).void }
  def preview(&content)
    div(class: "flex flex-wrap items-center justify-center gap-4 rounded-lg border px-3 py-8 sm:p-10", &content)
  end

  sig { params(source: String).void }
  def snippet(source)
    pre(class: "overflow-x-auto rounded-lg border bg-muted/50 p-4 text-sm") do
      code { source.strip }
    end
  end
end
