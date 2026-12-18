# typed: strict
# frozen_string_literal: true

class Views::Accounts::New < Views::Base
  # == Initialization ==

  sig { params(user: User).void }
  def initialize(user:)
    super()
    @user = user
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(title: "create account", class: "bg-muted", container_size: "calc(var(--spacing) * 90)") do |app_layout|
      app_layout.page_container(class: "flex-1 w-full justify-center") do
        Components::Card(class: "gap-4") do |card|
          card.header(class: "flex flex-col items-center gap-2") do
            image_tag("logo.png", class: "size-10")
            div do
              card.title(class: "text-lg text-center") do
                plain("welcome to ")
                span(class: "font-semibold") do
                  SmallerWorld.application.site_name
                end
              end
              card.description(class: "text-center text-xs") do
                "let's get you set up with an account!"
              end
            end
          end
          card.content do
            Components::AccountForm(user: @user)
          end
        end
      end
    end
  end
end
