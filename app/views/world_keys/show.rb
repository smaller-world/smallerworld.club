# typed: strict
# frozen_string_literal: true

class Views::WorldKeys::Show < Views::Base
  include Phlex::Rails::Helpers::FormWith

  # == Initialization ==

  sig { params(world_key: WorldKey, request_notification_permission: T::Boolean).void }
  def initialize(world_key:, request_notification_permission: false)
    super()
    @world_key = world_key
    @request_notification_permission = request_notification_permission
    @world = T.let(world_key.world!, World)
    @owner = T.let(@world.owner!, User)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "world settings", container_size: :md) do |app_layout|
      app_layout.with_navigation do |navigation_bar|
        navigation_bar.button_back_to(@world.name, @world)
      end

      if @request_notification_permission && (current_device = Current.device)
        app_layout.with_alert do
          Components::WorldEnableNotificationsAlert(
            current_device:,
            title: "hear abt new posts from #{@owner.name}!!",
            request_notification_permission: true,
          )
        end
      end

      app_layout.page_container do
        if authorized_post_types.any?
          Components::Card(size: :sm) do |card|
            card.header do
              card.title(class: "text-center") { "notification settings" }
            end
            card.content do
              Components::Form(
                @world_key,
                action: world_key_notifications_path(@world_key),
                method: :patch,
                class: "group/form flex flex-col gap-4",
                data: {
                  controller: "form-dirty",
                  action: "change->form-dirty#update reset->form-dirty#reset",
                },
              ) do |form|
                Components::FieldSet(class: "gap-2") do |field_set|
                  field_set.legend(
                    variant: :label,
                    class: "text-center text-muted-foreground mb-2",
                  ) do
                    plain("notify me")
                    whitespace
                    span(class: "font-normal") { "when there's a new" }
                  end
                  form.Field(:subscribed_post_type_ids).checkboxes(
                    authorized_post_types,
                    class: "flex flex-row justify-center flex-wrap gap-2",
                    data: {
                      track_dirty: form.field(:subscribed_post_type_ids).dom.array_name,
                    },
                  ) do |choice|
                    choice.label(class: "w-auto max-w-full cursor-pointer") do
                      Components::Field(
                        orientation: :horizontal,
                        class: "w-auto gap-1.5 px-2 py-1 text-xs",
                      ) do
                        choice.input
                        span(class: "truncate") { choice.item.name }
                      end
                    end
                  end
                  field_set.description(class: "text-center") do
                    "in #{@world.name}"
                  end
                end
                form.submit(
                  size: :sm,
                  class: "self-center group-not-data-dirty/form:hidden",
                ) do |button|
                  button.inline_start_icon("huge/floppy-disk")
                  span { "save changes" }
                end
              end
            end
            card.footer(class: "justify-center border-t without-notification-token-bridge:hidden") do
              form_with(
                url: test_device_push_token_path,
                class: "flex flex-col",
              ) do |form|
                form.hidden_field(:world_id, value: @world.id)
                Components::Button(type: :submit, variant: :link) do |button|
                  button.inline_start_icon("huge/notification-01")
                  span { "send test notification" }
                end
              end
            end
          end
        end

        Components::Card(size: :sm) do |card|
          card.header do
            card.title(class: "text-center") { "break-up zone" }
          end
          card.content(class: "flex flex-col items-center gap-1.5") do
            Components::Popover() do |popover|
              popover.with_trigger_button(variant: :secondary) do |button|
                button.inline_start_icon("huge/logout-02")
                span { "leave #{@world.name}" }
              end
              popover.with_content(class: "max-w-60") do |popover_content|
                popover_content.header(class: "text-center") do |popover_header|
                  popover_header.title { "are you sure?" }
                  popover_header.description do
                    "this action is permanent and cannot be undone"
                  end
                end
                Components::Form(@world_key, method: :delete) do |form|
                  form.submit(variant: :destructive, class: "w-full") do |button|
                    button.inline_start_icon("huge/heartbreak")
                    span { "really leave" }
                  end
                end
              end
            end

            button_link_to(
              "report #{@owner.name} and leave world",
              new_user_report_path(@owner, world_id: @world.id),
              icon: "huge/flag-01",
              class: "text-destructive",
            )
          end
        end
      end
    end
  end

  sig { returns(T::Array[PostType]) }
  def authorized_post_types
    @authorized_post_types ||= T.let(
      authorized_scope(@world.post_types).chronological.to_a,
      T.nilable(T::Array[PostType]),
    )
  end
end
