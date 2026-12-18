# typed: strict
# frozen_string_literal: true

class Views::Worlds::New < Views::Base
  # == Initialization ==

  sig { params(world: World).void }
  def initialize(world:)
    super()
    @world = world
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "create your world", container_size: :md) do |app_layout|
      app_layout.with_navigation do |navigation_bar|
        navigation_bar.button_back_to("your worlds", worlds_path)
      end

      app_layout.page_container do
        Components::HintAlert(message: "your world is the place where your posts live!")
        Components::WorldForm(world: @world)
      end
    end
  end
end
