# typed: strict
# frozen_string_literal: true

class Components::TryAppAlert < Components::Base
  # == Template ==

  sig { override.void }
  def view_template
    Components::Item(
      variant: :muted,
      role: "alert",
      **mix({ class: "@container" }, @attributes),
    ) do |item|
      item.media(variant: :image, class: "size-20") do
        image_tag("app_on_homescreen-square.png", alt: "")
      end
      item.content(class: "gap-2") do |item_content|
        div do
          item_content.title do
            "we made an app for you!"
          end
          item_content.description(class: "@max-sm:hidden") do
            plain("hi this is kai the developer... will u try my app?")
            whitespace
            span(
              class: "font-emoji text-base leading-none",
              aria: {
                hidden: "true",
              },
            ) do
              "🥺 👉 👈"
            end
          end
        end
        button_link_to(
          "get the app",
          install_path,
          variant: :outline,
          icon: "huge/app-store",
          size: :sm,
          class: "self-start gap-1.5",
        )
      end
    end
  end
end
