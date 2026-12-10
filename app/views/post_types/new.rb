# typed: strict
# frozen_string_literal: true

class Views::PostTypes::New < Views::Base
  # == Initialization ==

  sig { params(post_type: PostType, return_url: T.nilable(String)).void }
  def initialize(post_type:, return_url:)
    super()
    @post_type = post_type
    @return_url = return_url
    @world = T.let(@post_type.world!, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "new post type") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        if @return_url
          navigation_bar.button_link_to("back", @return_url, icon: "huge/link-backward")
        else
          navigation_bar.button_back_to(@world.name, @world)
        end
      end

      app_layout.page_container(class: "max-w-md") do
        Components::PostTypeForm(post_type: @post_type, return_url: @return_url)
      end
    end
  end
end
