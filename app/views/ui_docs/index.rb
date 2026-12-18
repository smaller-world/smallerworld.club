# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Index < Views::Base
  # == Configuration ==

  COMPONENTS = [ :accordion, :alert, :"dropdown-menu", :select, :toggle, :"toggle-group" ].freeze

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "ui", container_size: :xl) do |app_layout|
      app_layout.page_container(class: "gap-8") do
        # Header
        div(class: "space-y-2") do
          h1(class: "text-3xl font-bold tracking-tight") do
            "ui components"
          end
          p(class: "text-muted-foreground") do
            plain("a collection of components built with ")
            external_link_to("phlex", "https://www.phlex.fun/")
            plain(" and ")
            external_link_to("tailwindcss", "https://tailwindcss.com/")
            plain(", aiming for feature parity (and design parity) with ")
            external_link_to("shadcn/ui components", "https://ui.shadcn.com/docs/components")
            plain(".")
          end
        end

        # Component grid
        div(
          class: [
            "grid grid-cols-2 gap-3 sm:grid-cols-3 md:grid-cols-4",
            "font-medium [&_a]:hover:underline",
          ],
        ) do
          COMPONENTS.each do |component|
            link_to(component.to_s.tr("-", " ").humanize(capitalize: false), ui_doc_path(component))
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { params(body: String, url: String).void }
  def external_link_to(body, url)
    a(
      href: url,
      target: "_blank",
      rel: "noreferrer noopener nofollow",
      class: "link text-foreground",
    ) do
      body
    end
  end
end
