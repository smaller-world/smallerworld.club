# typed: strict
# frozen_string_literal: true

class Views::Posts::Index < Views::Base
  # == Initialization ==

  sig do
    params(
      current_user: User,
      world: World,
      post_type: T.nilable(PostType),
      favorited: T::Boolean,
      posts: T::Enumerable[Post],
      pagy: Pagy,
      replied_post_ids: T.nilable(T::Set[String]),
      active_reports_by_post_id: T.nilable(T::Hash[String, Report]),
    ).void
  end
  def initialize(
    current_user:,
    world:,
    post_type:,
    favorited:,
    posts:,
    pagy:,
    replied_post_ids:,
    active_reports_by_post_id:
  )
    super()
    @current_user = current_user
    @world = world
    @post_type = post_type
    @favorited = favorited
    @posts = posts
    @pagy = pagy
    @replied_post_ids = replied_post_ids
    @active_reports_by_post_id = active_reports_by_post_id
  end

  # == Template ==

  sig { override.void }
  def view_template
    can_post = allowed_to?(:manage?, @world)
    first_post = can_post && @posts.none? && !@world.posts.exists?

    turbo_frame_tag(@world, :posts) do
      div(class: "space-y-4") do
        ul(id: "post_items", class: "space-y-4 empty:hidden") do
          Components::WorldPostItems(
            current_user: @current_user,
            posts: @posts,
            replied_post_ids: @replied_post_ids,
            active_reports_by_post_id: @active_reports_by_post_id,
          )
        end
        Components::Empty(class: "[ul:not(:empty)+&]:hidden") do |empty|
          empty.header do
            empty.title(class: "text-muted-foreground") do
              if first_post
                plain("you haven't written anything yet...")
              elsif can_post && filtered?
                plain("no posts match this filter")
              else
                plain("#{@world.name} doesn't have any #{post_type_plural}")
              end
            end
            # empty.description do
            #   button_link_to("need some inspo on what to write?")
            # end
          end
          if can_post
            empty.content do
              if filtered? && !first_post
                Components::Button(type: :reset, form: dom_id(@world, :post_filters)) do
                  "clear filters"
                end
              else
                Components::NewPostDialog(world: @world) do |dialog|
                  dialog.with_trigger_button do |button|
                    button.inline_start_icon("huge/pencil-edit-01")
                    span { first_post ? "write your first post!" : "write a post" }
                  end
                end
              end
            end
          end
        end
        div(class: "flex flex-col items-center") do
          Components::WorldNextPageControl(
            id: "next_page_control",
            world: @world,
            post_type: @post_type,
            favorited: @favorited,
            pagy: @pagy,
          )
        end
      end

      turbo_stream_from(@world, :posts) unless filtered?
    end
  end

  private

  # == Helpers ==

  sig { returns(T::Boolean) }
  def filtered?
    @post_type.present? || @favorited
  end

  sig { returns(String) }
  def post_type_plural
    if @post_type
      @post_type.name.pluralize
    else
      "posts"
    end
  end
end
