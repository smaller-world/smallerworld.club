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
            div(class: "flex-1 flex items-center gap-x-2 gap-y-1 flex-wrap") do
              Components::Badge(variant: :secondary, class: "text-muted-foreground") do |badge|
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
                span(class: "font-normal") { @post_type.name }
              end

              time(
                class: "lowercase text-xs block",
                data: {
                  controller: "post-timestamp",
                  post_timestamp_datetime_value: @post.created_at.iso8601,
                },
              )
            end

            if allowed_to?(:manage?, @post)
              div(class: "flex items-center gap-0.5") do
                button_link_to(
                  "edit",
                  [ :edit, @post ],
                  variant: :ghost,
                  size: :xs,
                  icon: "huge/pencil-edit-01",
                )
                favorite_button
                copy_link_button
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
            span(class: "text-xs text-destructive") do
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
    Components::Button(
      variant: :ghost,
      size: :icon_xs,
      aria: { label: "copy secret link" },
      data: {
        controller: "clipboard tooltip",
        clipboard_copy_value: post_url(@post),
        tooltip_content_value: "secret link copied!",
        tooltip_trigger_value: "manual",
        action: "clipboard#copy clipboard:copied->tooltip#flash",
      },
    ) do
      Icon("huge/link-01", aria: { hidden: "true" })
    end
  end

  # sig { params(card: Components::Card).void }
  # def edit_menu(card:)
  #   Components::DropdownMenu() do |menu|
  #     menu.with_trigger_button(variant: :outline, size: :xs) do
  #       div(class: "relative h-full w-1.5") do
  #         div(class: "absolute bottom-0 top-0 -left-1.25 flex items-center") do
  #           Icon("huge/more-vertical", class: "size-3.5")
  #         end
  #       end
  #       span { "edit" }
  #     end

  #     menu.with_content(anchor: [ :bottom, :end ]) do |menu_content|
  #       menu_content.link_item_to([ :edit, @post ]) do
  #         Icon("huge/pencil-edit-01")
  #         span { "edit" }
  #       end
  #       form_with(
  #         url: @post,
  #         method: :delete,
  #         data: {
  #           controller: "haptic-bridge",
  #           action: "turbo:submit-end->haptic-bridge#vibrate",
  #         },
  #       ) do
  #         menu_content.button_item(
  #           type: :submit,
  #           variant: :destructive,
  #           data: {
  #             action: "dropdown-menu#preventAutoClose",
  #           },
  #         ) do
  #           Icon("huge/delete-01")
  #           span { "delete" }
  #         end
  #       end
  #     end
  #   end
  # end
end
