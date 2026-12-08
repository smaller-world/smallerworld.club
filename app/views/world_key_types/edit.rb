# typed: strict
# frozen_string_literal: true

class Views::WorldKeyTypes::Edit < Views::Base
  # == Initialization ==

  sig { params(key_type: WorldKeyType, return_url: T.nilable(String)).void }
  def initialize(key_type:, return_url:)
    super()
    @key_type = key_type
    @return_url = return_url
    @world = T.let(@key_type.world!, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "edit key type") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        if @return_url
          navigation_bar.button_link_to("back", @return_url, icon: "huge/link-backward")
        else
          navigation_bar.button_back_to("your friends", [ @world, :keys ])
        end
      end

      app_layout.page_container(class: "max-w-md gap-1.5") do
        Components::WorldKeyTypeForm(key_type: @key_type, return_url: @return_url)
        Components::ConfirmDeleteButton(
          url: world_key_type_path(@key_type, return_to: @return_url),
          description: "this key type will be removed from posts that use it.",
          class: "self-center",
        ) do
          "delete key type"
        end
      end
    end
  end
end
