# typed: strict
# frozen_string_literal: true

class Views::Worlds::Edit < Views::Base
  # == Initialization ==

  sig { params(world: World).void }
  def initialize(world:)
    super()
    @world = world
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "edit world") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        navigation_bar.button_back_to("world", @world)
      end

      app_layout.page_container(class: "max-w-md") do
        div(class: "flex flex-col gap-1.5") do
          Components::WorldForm(world: @world)
          Components::ConfirmDeleteButton(url: @world, class: "self-center") do
            "delete world"
          end
        end
      end
    end
  end
end
