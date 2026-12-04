# typed: strict
# frozen_string_literal: true

class Views::Posts::Edit < Views::Base
  # == Initialization ==

  sig { params(post: Post).void }
  def initialize(post:)
    super()
    @post = post
    @world = T.let(post.world!, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "edit post") do |app_layout|
      app_layout.with_navigation do
        button_back_to(
          @world.name,
          @world,
          variant: :secondary,
        )
      end

      app_layout.page_container(class: "gap-0.5") do
        Components::PostForm(post: @post)
        Components::ConfirmDeleteButton(
          url: @post,
          variant: :link,
          class: "self-center text-muted-foreground",
        ) do
          "delete post"
        end
      end
    end
  end
end
