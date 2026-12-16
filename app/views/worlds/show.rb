# typed: strict
# frozen_string_literal: true

class Views::Worlds::Show < Views::Base
  # == Initialization ==

  sig do
    params(
      current_user: User,
      world: World,
      only_post_type: T.nilable(PostType),
      favorited: T::Boolean,
      celebrate: T::Boolean,
      request_notification_permission: T::Boolean,
      new_post_dialog_open: T::Boolean,
      turbo_frame_request: T::Boolean,
    ).void
  end
  def initialize(
    current_user:,
    world:,
    only_post_type:,
    favorited:,
    celebrate:,
    request_notification_permission:,
    new_post_dialog_open:,
    turbo_frame_request:
  )
    super()
    @current_user = current_user
    @world = world
    @only_post_type = only_post_type
    @favorited = favorited
    @celebrate = celebrate
    @request_notification_permission = request_notification_permission
    @new_post_dialog_open = new_post_dialog_open
    @turbo_frame_request = turbo_frame_request

    @owner = T.let(@world.owner!, User)
    @world_key = T.let(
      @world.keys.find_by(recipient: @current_user),
      T.nilable(WorldKey),
    )
  end

  # == Template ==

  sig { override.void }
  def view_template
    review_pending = allowed_to?(:manage?, @world) && @world.key_types_review_pending?
    Components::AppLayout(page_title: @world.name) do |app_layout|
      if review_pending && @turbo_frame_request
        app_layout.with_head { meta(name: "turbo-visit-control", content: "reload") }
      end

      app_layout.with_navigation(class: "max-w-lg") do |navigation_bar|
        navigation_buttons(navigation_bar)
      end

      if @current_user == @owner
        if (current_device = Current.device)
          app_layout.with_alert do
            Components::WorldEnableNotificationsAlert(
              current_device:,
              title: "know when friends react to your posts :)",
            )
          end
        end
        # app_layout.with_alert do
        #   v1_post_import_frame
        # end
      else
        if (current_device = Current.device)
          app_layout.with_alert do
            Components::WorldEnableNotificationsAlert(
              current_device:,
              title: "hear abt new posts from #{@owner.name}!!",
              request_notification_permission: @request_notification_permission,
            )
          end
        end
        if (own_inaccessible_worlds = @current_user
            .owned_worlds_without_key_or_invitation_for(@owner)
            .to_a
            .presence) &&
            # If the owner is already invited to one of the user's worlds, don't show this
            # alert.
            own_inaccessible_worlds.size == @current_user.owned_worlds.size
          app_layout.with_alert do
            Components::WorldInvitationAlert(
              recipient: @owner,
              worlds: own_inaccessible_worlds,
              class: "notifications-disabled:hidden",
            )
          end
        end
      end

      app_layout.page_container(class: "max-w-lg") do
        div(class: "flex flex-col gap-6") do
          section(class: "flex flex-col items-center gap-2") do
            div(
              class: "relative mt-2",
              data: {
                controller: "confetti",
                confetti_emoji_value: "🎉",
                confetti_canvas_id_value: SmallerWorld.application.confetti_canvas_id,
              },
            ) do
              image_tag(
                @world.page_icon_variant,
                id: dom_id(@world, :page_icon),
                class: "world-icon",
                data: {
                  turbo_permanent: true,
                  confetti_target: "position",
                },
              )
              if @celebrate
                div(
                  hidden: true,
                  data: {
                    turbo_temporary: true,
                    action: "turbo:load@document->confetti#launch",
                  },
                )
              end
              if allowed_to?(:manage?, @world)
                Components::NewWorldKeyGrantButton(
                  world: @world,
                  class: "absolute -top-2 -right-2",
                  data: {
                    controller: "return-to-self",
                  },
                )
              end
            end
            h1(class: "text-2xl text-center") do
              @world.name
            end
            if (blurb = @world.blurb)
              p(class: "whitespace-pre-wrap text-center text-muted-foreground text-sm") do
                auto_link(
                  blurb,
                  html: {
                    class: "underline underline-offset-4",
                    target: "_blank",
                    rel: "noopener noreferrer nofollow",
                  },
                ) do |text|
                  # Normalize URL (strip protocol)
                  Addressable::URI.parse(text).omit(:scheme).to_s.delete_prefix("//")
                end
              end
            end
          end

          if allowed_to?(:manage?, @world)
            section(class: "flex gap-2 justify-center") do
              Components::NewPostDialog(
                world: @world,
                open: @new_post_dialog_open,
              ) do |dialog|
                dialog.with_trigger_button(
                  size: :lg,
                  class: "world-action-button group/new-post-button relative",
                  data: {
                    controller: "post-draft-info",
                    post_draft_info_world_id_value: @world.id,
                    action: "page-visibility:visible@document->post-draft-info#update",
                  },
                ) do |button|
                  button.inline_start_icon(
                    "huge/quill-write-02",
                    class: "group-data-draft-available/new-post-button:hidden",
                  )
                  button.inline_start_icon(
                    "huge/more-horizontal-circle-02",
                    class: "group-not-data-draft-available/new-post-button:hidden",
                  )
                  span { "new post" }
                end
              end
              button_link_to(
                "your friends",
                [ @world, :keys ],
                variant: :secondary,
                size: :lg,
                icon: "huge/user-group",
                class: "world-action-button",
              )
            end
          end
        end

        div(class: "flex flex-col gap-4") do
          Components::WorldPostFiltersForm(
            world: @world,
            currently_showing_favorited: @favorited,
            current_post_type: @only_post_type,
          )

          turbo_frame_tag(
            dom_id(@world, :posts),
            src: [
              @world,
              :posts,
              type_id: @only_post_type&.id,
              favorited: ("1" if @favorited),
            ],
            target: "_top",
            class: "world-posts-frame",
            data: {
              controller: "frame-reload",
              turbo_permanent: true,
            },
          ) do
            div(class: "space-y-4") do
              3.times do
                Components::PostCardSkeleton()
              end
            end
          end
        end
      end

      if review_pending
        Components::WorldKeyTypesReviewDialog(review: WorldKeyTypesReview.new(world: @world))
      end

      Components::AccountAppVisitForm(current_user: @current_user)
      if @world_key
        Components::WorldKeyWorldVisitForm(world_key: @world_key)
      end
    end
  end

  private

  # == Helpers ==

  sig { params(navigation_bar: Components::AppNavigationBar).void }
  def navigation_buttons(navigation_bar)
    navigation_bar.button_back_to("your worlds", worlds_path)

    if allowed_to?(:manage?, @world)
      navigation_bar.button_link_to(
        "edit",
        [ :edit, @world ],
        icon: "huge/pencil-edit-01",
        data: {
          controller: "button-bridge",
        },
      )
    elsif @world_key
      navigation_bar.button_link_to(
        "settings",
        @world_key,
        icon: "huge/settings-01",
        data: {
          controller: "button-bridge",
          bridge_ios_image: "gearshape.fill",
          bridge_android_image: "settings",
        },
      )
    end
  end

  sig { void }
  def v1_post_import_frame
    if @owner.has_v1_account?
      turbo_frame_tag(
        :v1_posts_import,
        src: [ @world, :v1_posts_import ],
        class: "contents",
        data: {
          controller: "frame-reload frame-reset",
        },
      )
      turbo_stream_from(@world, :v1_posts_import, hidden: true)
    end
  end
end
