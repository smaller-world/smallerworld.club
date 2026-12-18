# typed: strict
# frozen_string_literal: true

class Components::PostCard < Components::Base
  include Phlex::Rails::Helpers::FormWith

  # == Initialization ==

  sig do
    params(
      post: Post,
      active_report: T.nilable(Report),
      replied: T::Boolean,
      async_reactions: T::Boolean,
      auto_collapse: T::Boolean,
      frame: T::Hash[Symbol, T.untyped],
      attributes: T.untyped,
    ).void
  end
  def initialize(
    post:,
    active_report: post.reports.not_dismissed.chronological.last,
    replied: if (current_user = Current.user)
               post.reply_initiations.exists?(replier: current_user)
             else
               false
             end,
    async_reactions: false,
    auto_collapse: true,
    frame: {},
    **attributes
  )
    super(**attributes)
    @post = post
    @active_report = active_report
    @replied = replied
    @async_reactions = async_reactions
    @auto_collapse = auto_collapse
    @frame_options = frame
    @post_type = T.let(@post.type!, PostType)
  end

  # == Template ==

  sig { override.void }
  def view_template
    turbo_frame_tag(@post, :card, target: "_top", **@frame_options) do
      Components::Card(size: :sm, **mix(
        {
          class: "post-card",
          data: {
            reported: @active_report.present?,
          },
        },
        @attributes,
      )) do |card|
        card.header do
          card.description do
            div(class: "flex-1 flex items-center gap-x-2") do
              Components::Badge(
                variant: :secondary,
                class: "text-muted-foreground shrink min-w-0 [>[data-icon]]:shrink-0",
              ) do |badge|
                if (emoji = @post.emoji)
                  div(
                    class: "font-emoji text-md mr-0.5 align-baseline leading-none",
                    data: { icon: :inline_start },
                  ) do
                    emoji
                  end
                elsif (icon = @post_type.icon)
                  badge.inline_start_icon(icon)
                end
                span(class: "font-normal shrink min-w-0 truncate") do
                  @post_type.name
                end
              end

              time(
                class: "lowercase text-xs block shrink-0",
                data: {
                  controller: "post-timestamp",
                  post_timestamp_datetime_value: @post.created_at.iso8601,
                },
              )
            end

            if allowed_to?(:manage?, @post)
              div(class: "flex items-center gap-0.5") do
                favorite_button
                copy_link_button
                Components::DropdownMenu() do |menu|
                  menu.with_trigger_button(
                    variant: :ghost,
                    size: :icon_sm,
                    class: "w-auto h-auto py-1 rounded-md",
                  ) do
                    Icon("huge/more-vertical")
                  end
                  menu.with_content(
                    anchor: [ :bottom, :end ],
                    class: "w-fit",
                  ) do |menu_content|
                    menu_content.link_item_to([ :edit, @post ]) do
                      Icon("huge/pencil-edit-01", aria: { hidden: true })
                      span { "edit post" }
                    end

                    menu_content.button_item(data: {
                      controller: "clipboard flash-text",
                      clipboard_copy_value: post_url(@post),
                      flash_text_content_value: "secret link copied!",
                      action: [
                        "clipboard#copy",
                        "clipboard:copied->flash-text#flash",
                        "dropdown-menu#preventAutoClose",
                        "flash-text:restore->dropdown-menu#close",
                      ],
                    }) do
                      Icon("huge/link-01", aria: { hidden: "true" })
                      span(data: { flash_text_target: "container" }) do
                        "copy secret link"
                      end
                      Components::Badge(class: "text-primary-foreground") do
                        "beta"
                      end
                    end
                  end
                end
              end
            else
              Components::DropdownMenu() do |menu|
                menu.with_trigger_button(
                  variant: :ghost,
                  size: :icon_sm,
                  class: "w-auto h-auto py-1 rounded-md",
                ) do
                  Icon("huge/more-vertical")
                end
                menu.with_content(
                  anchor: [ :bottom, :end ],
                  class: "min-w-36",
                ) do |menu_content|
                  menu_content.link_item_to([ :new, @post, :report ], variant: :destructive) do
                    Icon("huge/flag-01")
                    span { "report post" }
                  end
                end
              end
            end
          end
          if (title = @post.title)
            card.title { title }
          end
        end
        card.content do
          div(
            class: "post-card-body",
            data: {
              controller: "expand",
              collapsed: ("false" unless @auto_collapse),
              user_expanded: (true unless @auto_collapse),
            },
          ) do
            div(
              class: "post-card-expand-content",
              data: {
                expand_target: "content",
              },
            ) do
              @post.body.to_s
            end
            div(class: "post-card-expand-control") do
              Components::Button(
                variant: :ghost,
                size: :sm,
                data: {
                  expand_target: "control",
                  action: "expand#trigger",
                },
              ) do |button|
                button.inline_start_icon("huge/unfold-more")
                span { "show more" }
              end
            end
          end
          if (images = @post.ordered_images_thumbnails.presence)
            Components::ImageStack(images:)
          end
        end
        card.footer do
          if @active_report
            span(class: "text-xs text-center text-destructive mx-auto text-balance") do
              if @active_report.resolution == "upheld"
                plain("this post has been removed by our team (#{@active_report.category})")
              else
                plain("this post has been reported and is pending review from our team.")
              end
            end
          else
            if @async_reactions
              Components::AsyncPostReactions(post: @post)
            else
              Components::PostReactions(post: @post)
            end
            if allowed_to?(:reply?, @post)
              Components::ReplyInitiationForm(
                reply_initiation: @post.reply_initiations.build,
                replied: @replied,
              )
            end
          end
        end
      end

      turbo_stream_from(@post)
    end
  end

  private

  # == Helpers ==

  sig { void }
  def favorite_button
    action = @post.favorited? ? :unfavorite : :favorite
    form_with(model: [ action, @post ], method: :post, data: {
      controller: "haptic-bridge",
      action: "turbo:submit-end->haptic-bridge#vibrate",
    }) do
      Components::Button(
        type: :submit,
        variant: :ghost,
        size: :icon_xs,
        class: "post-card-favorite-button",
        aria: { label: "#{action} post" },
        data: {
          favorited: ("" if @post.favorited?),
        },
      ) do
        Icon("huge/star", aria: { hidden: "true" })
      end
    end
  end

  sig { void }
  def copy_link_button
  end
end
