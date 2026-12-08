# typed: strict
# frozen_string_literal: true

class Views::UiDocs::DropdownMenu < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("dropdown menu", "displays actions in a menu triggered by a button.") do
      preview do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_button(variant: :outline) { "open" }
          menu.with_content do |items|
            items.group(label: "my account") do
              items.button_item { "profile" }
              items.button_item { "billing" }
              items.button_item { "settings" }
            end
            items.separator
            items.group do
              items.button_item { "team" }
              items.button_item(disabled: true) { "api" }
            end
            items.separator
            items.button_item { "log out" }
          end
        end
      end

      doc_section("usage") do
        snippet(<<~RUBY_EXAMPLE)
          Components::DropdownMenu() do |menu|
            menu.with_trigger_button(variant: :outline) { "open" }
            menu.with_content do |items|
              items.group(label: "my account") do
                items.button_item { "profile" }
                items.button_item { "billing" }
              end
              items.separator
              items.group do
                items.button_item { "team" }
                items.button_item { "subscription" }
              end
            end
          end
        RUBY_EXAMPLE
      end

      example("basic", "use a group label to name related actions and a separator to divide them.") do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_button(variant: :outline) { "open" }
          menu.with_content do |items|
            items.group(aria: { labelledby: "dropdown-menu-docs-account" }) do
              items.label(id: "dropdown-menu-docs-account", inset: true) { "my account" }
              items.button_item(inset: true) { "profile" }
              items.button_item(inset: true) { "billing" }
              items.button_item(inset: true) { "settings" }
            end
            items.separator
            items.button_item { "github" }
            items.button_item { "support" }
            items.button_item(disabled: true) { "api" }
          end
        end
      end

      example("icons", "combine icons with labels for quick scanning.") do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_button(variant: :outline) { "open" }
          menu.with_content do |items|
            items.button_item do
              Icon("huge/user-circle")
              plain("profile")
            end
            items.button_item do
              Icon("huge/credit-card")
              plain("billing")
            end
            items.button_item do
              Icon("huge/settings-01")
              plain("settings")
            end
            items.separator
            items.button_item do
              Icon("huge/logout-02")
              plain("log out")
            end
          end
        end
      end

      example("destructive", "use variant: :destructive for irreversible actions.") do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_button(variant: :outline) { "actions" }
          menu.with_content do |items|
            items.group do
              items.button_item do
                Icon("huge/pencil-edit-01")
                plain("edit")
              end
              items.button_item do
                Icon("huge/share-01")
                plain("share")
              end
            end
            items.separator
            items.group do
              items.button_item(variant: :destructive) do
                Icon("huge/delete-01")
                plain("delete")
              end
            end
          end
        end
      end

      example("avatar", "give an avatar trigger an accessible name.") do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_button(variant: :ghost, size: :icon, class: "rounded-full", aria: { label: "account menu" }) do
            span(class: "grid size-8 place-items-center rounded-full bg-muted text-xs") { "lr" }
          end
          menu.with_content(anchor: [ :bottom, :end ]) do |items|
            items.group do
              items.button_item do
                Icon("huge/checkmark-badge-01")
                plain("account")
              end
              items.button_item do
                Icon("huge/credit-card")
                plain("billing")
              end
              items.button_item do
                Icon("huge/notification-01")
                plain("notifications")
              end
            end
            items.separator
            items.button_item do
              Icon("huge/logout-02")
              plain("sign out")
            end
          end
        end
      end

      example("badge trigger and positioning", "set --anchor-gap for distance from the trigger and --anchor-offset for a cross-axis nudge.") do
        Components::DropdownMenu() do |menu|
          menu.with_trigger_badge(variant: :outline) { "documentation" }
          menu.with_content(
            anchor: [ :bottom, :start ],
            anchor_strategy: :fixed,
            class: "[--anchor-gap:12px] [--anchor-offset:8px]",
          ) do |items|
            items.link_item_to(ui_docs_path) { "all components" }
            items.link_item(href: "#api-reference") { "api reference" }
          end
        end
      end

      rtl_example do
        trigger, account, profile, billing, settings, log_out = case example_language
        when "ar" then [ "افتح القائمة", "الحساب", "الملف الشخصي", "الفوترة", "الإعدادات", "تسجيل الخروج" ]
        when "he" then [ "פתח תפריט", "חשבון", "פרופיל", "חיוב", "הגדרות", "התנתק" ]
        else [ "open", "account", "profile", "billing", "settings", "log out" ]
        end
        rtl = example_language != "en"

        Components::DropdownMenu(dir: rtl ? "rtl" : "ltr", lang: example_language) do |menu|
          menu.with_trigger_button(variant: :outline) { trigger }
          menu.with_content(anchor: [ :bottom, rtl ? :end : :start ]) do |items|
            items.group(label: account) do
              items.button_item do
                Icon("huge/user-circle")
                plain(profile)
              end
              items.button_item do
                Icon("huge/credit-card")
                plain(billing)
              end
              items.button_item do
                Icon("huge/settings-01")
                plain(settings)
              end
            end
            items.separator
            items.button_item(variant: :destructive) { log_out }
          end
        end
      end

      doc_section("api reference") do
        api_entry("with_trigger_button", "renders a button trigger. accepts button variants, sizes and html attributes.", "variant, size", "Symbol", ":default, :default")
        api_entry("with_trigger_badge", "renders a button with badge styling. accepts badge variants and html attributes.", "variant", "Symbol", ":default")
        api_entry("with_content", "places the menu on :top, :right, :bottom or :left. pair the side with :start or :end to align it.", "anchor", "Symbol or Array[Symbol]", "[:bottom, :start]")
        api_entry("with_content", "chooses :absolute or :fixed positioning. nil uses the elements default, :absolute.", "anchor_strategy", "Symbol or nil", "nil")
        api_entry("with_content", "opens the menu when it mounts.", "open", "Boolean", "false")
        api_entry("with_content", "sets the distance from the trigger and nudges the menu along the other axis. positive offsets move it right for top or bottom anchors and down for left or right anchors.", "--anchor-gap, --anchor-offset", "CSS lengths", "var(--spacing), 0px")
        api_entry("group", "groups related items. a label generates visible text and an accessible name.", "label", "String or nil", "nil")
        api_entry("label", "renders a custom group label. pass its id as the group's aria-labelledby to name the group.", "inset", "Boolean", "false")
        api_entry("separator", "renders a horizontal divider between items or groups.", "—", "—", "—")
        api_entry("button_item, link_item, link_item_to", "renders a button, an anchor with href, or an anchor resolved by rails url_for. use :destructive for irreversible actions. disabled items can receive menu focus and block activation.", "variant, inset, disabled", "Symbol, Boolean, Boolean", ":default, false, false")
      end
    end
  end
end
