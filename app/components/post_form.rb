# typed: strict
# frozen_string_literal: true

class Components::PostForm < Components::Base
  # == Initialization ==

  sig do
    params(
      post: Post,
      restore_draft: T::Boolean,
      attributes: T.untyped,
    ).void
  end
  def initialize(post:, restore_draft: false, **attributes)
    super(**attributes)
    @post = post
    @restore_draft = restore_draft

    @post_type = T.let(@post.type!, PostType)
    @world = T.let(@post.world!, World)
    @key_types = T.let(
      @world.key_types.alphabetical(missing_keys_last: true),
      WorldKeyType::PrivateAssociationRelation,
    )
    @world_keys_by_type_id = T.let(
      @world.keys.includes(:recipient).group_by(&:type_id),
      T::Hash[String, T::Array[WorldKey]],
    )
    @delivered_notification_recipient_ids = T.let(
      @post.notifications.delivered.pluck(:recipient_id).to_set,
      T::Set[String],
    )
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @post,
      id: "post_form",
      action:,
      **mix(
        {
          class: "post-form",
          data: {
            controller: token_list(
              "post-form-type",
              "post-form-recipient-controls",
              "post-form-sharing-notification-defaults",
              "submit",
              "haptic-bridge",
              "post-draft" => @post.new_record?,
            ),
            post_form_type_edit_url_template_value: edit_post_type_path(":post_type_id"),
            post_draft_world_id_value: (@world.id if @post.new_record?),
            post_draft_restoring_value: @restore_draft,
            action: token_list(
              "turbo:submit-end->haptic-bridge#vibrate" => !@restore_draft,
              "turbo:submit-end->post-draft#maybeClear" => @post.new_record?,
              "turbo:load@document->post-draft#restore:once" => @post.new_record? && @restore_draft,
            ),
          },
        },
        @attributes,
      ),
    ) do |form|
      div(class: "flex flex-col gap-4") do
        type_row(form)
        title_row(form)
        body_field(form)
      end
      images_field(form)
      div(class: "flex flex-col gap-3") do
        sharing_card(form)
        div(class: "flex flex-col gap-1.5") do
          form.submit(size: :lg) do |button|
            if @post.new_record?
              button.inline_start_icon("huge/mail-send-01")
              span { "submit post" }
            else
              button.inline_start_icon("huge/floppy-disk")
              span { "save changes" }
            end
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(String) }
  def action
    if @restore_draft
      restore_world_post_draft_path(@world)
    elsif @post.new_record?
      world_posts_path(@world)
    else
      post_path(@post)
    end
  end

  sig { returns(T::Boolean) }
  def can_save_draft?
    @post.new_record? && !@restore_draft
  end

  sig { params(form: Components::Form[Post]).void }
  def type_row(form)
    div(class: "flex flex-col gap-1") do
      div(class: "flex gap-0") do
        form.wrapped(
          form.field(:type_id).select(
            @post.world_post_types.select(:id, :icon, :name),
            data: {
              post_form_type_target: "select",
              action: token_list(
                "change->post-form-type#update",
                "change->post-form-recipient-controls#updateNotificationEligibility",
                "change->post-draft#save" => can_save_draft?,
              ),
            },
          ) do |select|
            select.with_trigger(class: "post-form-select-trigger") do
              "post type"
            end
            select.with_content(class: "w-fit") do |select_content|
              select_content.group do
                select.options.each do |post_type|
                  select_content.item(value: post_type.id) do
                    div(class: "flex items-center gap-2") do
                      Icon(post_type.icon)
                      span { post_type.name }
                    end
                  end
                end
              end
            end
          end,
          label: false,
          error: false,
          class: "w-auto",
        )
        button_link_to(
          "edit",
          [ :edit, @post_type ],
          size: :sm,
          class: "text-muted-foreground font-normal px-2 mt-0.5",
          data: {
            post_form_type_target: "editAnchor",
            controller: "return-to-self",
          },
        )
      end
      form.error_for(:type_id, class: "text-xs")
    end
  end

  sig { params(form: Components::Form[Post]).void }
  def title_row(form)
    Components::FieldGroup(class: "flex-row gap-3") do
      form.wrapped(
        form.field(:emoji).emoji(data: {
          action: token_list("change->post-draft#save" => can_save_draft?),
        }),
        label: false,
        error: false,
        **mix({ class: "flex-0" }, form.error_tooltip_attributes_for(:emoji)),
      )
      form.wrapped(
        form.field(:title).text(
          placeholder: "a title!",
          data: {
            action: token_list("change->post-draft#save" => can_save_draft?),
          },
        ),
        label: false,
        class: "flex-1",
      )
    end
  end

  sig { params(form: Components::Form[Post]).void }
  def body_field(form)
    Components::Field(invalid: form.invalid?(:body)) do |field|
      form.Field(:body).lexxy(
        placeholder: "something i want to share...",
        required: !@restore_draft,
        class: "min-h-36",
        data: {
          action: token_list(
            "keydown.meta+enter->submit#request",
            "lexxy:change->post-draft#save" => can_save_draft?,
          ),
        },
      )
      form.error_for(:body, class: "text-center")
      field.description(
        class: [
          "text-center text-xs transition-opacity",
          "data-fade:opacity-50 data-fade:duration-400",
        ],
        data: {
          post_draft_target: "savedTimestampLabel",
        },
      ) do
        "write freely! your posts are encrypted."
      end
    end
  end

  sig { params(form: Components::Form[Post]).void }
  def images_field(form)
    div(class: "flex flex-col gap-2", data: { controller: "transition-group" }) do
      unless @post.images.attached?
        Components::Button(
          type: :button,
          variant: :outline,
          class: "self-center",
          data: {
            transition_group_target: "item",
            controller: "transition",
            action: "transition#leave transition:transitioned->transition-group#startNext",
            transition_leave: "transition-all duration-100 ease-out",
            transition_leave_end: "opacity-0 scale-95",
          },
        ) do |button|
          button.inline_start_icon("huge/image-01")
          span { "add pics" }
        end
      end

      form.wrapped(
        form.field(:images).uppy_group(
          value: @post.ordered_images_blobs,
          max_number_of_files: 4,
          allowed_file_types: [
            "image/png",
            "image/jpeg",
            "image/gif",
            "image/heic",
            "image/webp",
            "image/svg+xml",
            "image/avif",
          ],
          preview_fit: :contain,
          class: "grid grid-cols-2 mt-1",
          dropzone_class: "aspect-square",
          data: {
            action: token_list(
              "uppy:error->field-error#show",
              "uppy:uploaded->post-draft#save" => can_save_draft?,
              "uppy-group:removed->post-draft#save" => can_save_draft?,
            ),
          },
        ),
        label: "add up to 4 pics",
        error: {
          data: {
            field_error_target: "error",
          },
        },
        class: class_names("hidden" => !@post.images.attached?),
        data: {
          transition_group_target: "item",
          controller: "field-error transition",
          action: "transition-group:start->transition#enter",
          transition_enter: "transition-all duration-200 ease-in",
          transition_enter_start: "opacity-0 scale-95",
        },
      )
    end
  end

  sig { params(form: Components::Form[Post]).void }
  def sharing_card(form)
    Components::Card(size: :sm, data: { controller: "checkbox-mirror" }) do |card|
      card.content(class: "flex flex-col gap-4") do
        Components::FieldSet(class: "flex-row items-start") do |field_set|
          field_set.legend(element: :span, variant: :label, class: "mb-0 font-heading") do
            "shared with..."
          end
          form.Field(:visible_to_key_type_ids).checkboxes(
            @key_types,
            class: "flex-1 flex-row flex-wrap justify-end gap-2",
          ) do |choice|
            choice.label(
              class: "w-auto cursor-pointer has-data-checked:border-key-foreground",
              data: {
                key_color: choice.item.color,
              },
            ) do
              Components::Field(
                orientation: :horizontal,
                class: "w-auto px-2 py-1 text-key-foreground",
              ) do |field|
                field.title(class: "text-xs gap-1.5") do
                  Icon("huge/key-02")
                  span { choice.item.name }
                end
                choice.input(
                  class: "visually-hidden",
                  input: {
                    data: {
                      checkbox_mirror_target: "source",
                      post_form_recipient_controls_target: "keyTypeInput",
                      action: token_list(
                        "checkbox-mirror#sync",
                        "change->post-draft#save" => can_save_draft?,
                      ),
                    },
                  },
                )
              end
            end
          end
        end

        Components::FieldSet(class: "flex-row items-start not-has-checked:hidden") do |field_set|
          field_set.legend(element: :span, variant: :label, class: "mb-0 font-heading text-sm") do
            "and also..."
          end
          form.Field(:visible_to_user_ids).checkboxes(
            @post.world_key_recipients,
            class: "flex-1 flex-row flex-wrap justify-end gap-2",
          ) do |choice|
            choice.label(class: "w-auto not-has-checked:hidden") do
              Components::Field(
                orientation: :horizontal,
                class: "w-auto px-2 py-1",
                data: {
                  disabled: "true",
                },
              ) do |field|
                field.title(class: "text-xs gap-1.5") do
                  Icon("huge/user")
                  span { choice.item.name }
                end
                choice.input(
                  class: "visually-hidden",
                  readonly: true,
                  input: {
                    data: {
                      post_form_recipient_controls_target: "visibleToUserIdInput",
                    },
                  },
                )
              end
            end
          end
        end

        Components::FieldSet(class: "flex-row items-start not-has-checked:hidden") do |field_set|
          field_set.legend(element: :span, variant: :label, class: "mb-0 font-heading text-sm") do
            "but not with..."
          end
          form.Field(:hidden_from_user_ids).checkboxes(
            @post.world_key_recipients,
            class: "flex-1 flex-row flex-wrap justify-end gap-2",
          ) do |choice|
            choice.label(class: "w-auto not-has-checked:hidden") do
              Components::Field(
                orientation: :horizontal,
                class: "w-auto px-2 py-1",
                data: {
                  disabled: "true",
                },
              ) do |field|
                field.title(class: "text-xs gap-1.5") do
                  Icon("huge/user")
                  span { choice.item.name }
                end
                choice.input(
                  class: "visually-hidden",
                  readonly: true,
                  input: {
                    data: {
                      post_form_recipient_controls_target: "hiddenFromUserIdInput",
                    },
                  },
                )
              end
            end
          end
        end

        Components::FieldSeparator()

        Components::FieldSet(class: "flex-row flex-wrap gap-0") do |field_set|
          field_set.legend(element: :span, variant: :label, class: "mb-0.5 font-heading") do
            "notifications"
          end
          previously_notified_user_ids = @post.notifications.pluck(:recipient_id).to_set
          Components::Field(orientation: :horizontal, class: "flex-1 justify-end") do |field|
            field.content(class: "flex-initial") do
              form.label_for(
                :notify_by_default,
                class: "font-normal inline group-not-has-checked/field:text-muted-foreground",
              ) do
                span(class: "group-not-has-checked/field:hidden") { "on" }
                span(class: "group-has-checked/field:hidden") { "off" }
                whitespace
                plain("by default")
              end
            end
            form.Field(:notify_by_default).switch(
              input: {
                data: {
                  checkbox_mirror_target: "source",
                  action: token_list(
                    "checkbox-mirror#sync",
                    "change->post-form-sharing-notification-defaults#update",
                    "change->post-draft#save" => can_save_draft?,
                  ),
                },
              },
            )
          end

          saved_user_ids_to_notify_value = if @post.persisted? && (user_ids = @post.user_ids_to_notify_in_database)
            user_ids.to_json
          end
          div(
            class: "w-full",
            hidden: true,
            data: {
              controller: "post-form-notifications-preview",
              post_form_notifications_preview_saved_user_ids_to_notify_value: saved_user_ids_to_notify_value,
              post_form_notifications_preview_suppressed_value: ("" if @post.reports.not_dismissed.exists?),
            },
            aria: {
              live: "polite",
            },
          ) do
            p(
              class: "field-description text-xs",
              data: {
                post_form_notifications_preview_target: "preview",
              },
            )
            # Let drafts without saved notification choices inherit the
            # server-defined default.
            unless @restore_draft
              input(type: :hidden, name: "post[user_ids_to_notify][]", value: "")
            end
            @world_keys_by_type_id.values.flatten.each do |world_key|
              user = world_key.recipient!
              selection = recipient_sharing_selection(world_key)
              delivered = @delivered_notification_recipient_ids.include?(user.id)
              input(
                type: "checkbox",
                name: "post[user_ids_to_notify][]",
                value: user.id,
                checked: selection == "notify" && @post.user_ids_to_notify.include?(user.id),
                disabled: delivered && world_key.muted_post_type_ids.include?(@post.type_id),
                hidden: true,
                data: {
                  user_name: user.name,
                  already_notified: ("" if previously_notified_user_ids.include?(user.id)),
                  post_form_notifications_preview_target: "userIdInput",
                  post_form_recipient_controls_target: "userIdToNotifyInput",
                  action: "change->post-form-notifications-preview#update",
                },
              )
            end
          end
        end
      end

      card.footer(class: "flex justify-center") do
        Components::Dialog() do |dialog|
          dialog.with_trigger_button(
            variant: :secondary,
            size: :sm,
          ) do |button|
            button.inline_start_icon("huge/settings-01")
            span { "advanced settings" }
          end
          dialog.with_content do |dialog_content|
            dialog_content.header do |dialog_header|
              dialog_header.title do
                "share this post with..."
              end
            end
            sharing_dialog_body(dialog_content)
          end
        end
      end
    end
  end

  sig { params(dialog_content: Components::Dialog::Content).void }
  def sharing_dialog_body(dialog_content)
    dialog_content.scrollbody(class: "flex flex-col gap-4") do
      Components::Field(orientation: :horizontal, class: "px-4") do |field|
        field.label(
          for: "post_form_notify_by_default_mirror",
          class: [
            "group-not-has-checked/field:text-muted-foreground",
            "*:flex *:items-center *:gap-2",
          ],
        ) do
          div(class: "group-not-has-checked/field:hidden") do
            Icon("huge/bell-ring")
            span { "send notifications by default" }
          end
          div(class: "group-has-checked/field:hidden") do
            Icon("huge/bell-off")
            span { "no notifications by default" }
          end
        end
        Components::Switch(
          id: "post_form_notify_by_default_mirror",
          checked: @post.notify_by_default?,
          value: "1",
          input: {
            data: {
              checkbox_mirror_target: "mirror",
              checkbox_mirror_name: "post[notify_by_default]",
              action: "checkbox-mirror#sync",
            },
          },
        )
      end

      Components::FieldGroup(class: "gap-4") do
        @key_types.each_with_index do |key_type, index|
          world_keys = @world_keys_by_type_id.fetch(key_type.id) { [] }
          Components::Card(
            size: :sm,
            data: {
              key_color: key_type.color,
              controller: "post-form-sharing-key-type-defaults",
            },
            class: "post-form-sharing-dialog-key-type-card",
          ) do |card|
            card.header do
              Components::Field(orientation: :horizontal) do |field|
                input_id = "post_visible_to_key_type_ids_#{index}_mirror"
                field.label(for: input_id, class: "cursor-pointer") do
                  div do
                    span(class: "group-not-has-checked/field:hidden") do
                      "shared with"
                    end
                    span(class: "group-has-checked/field:hidden text-muted-foreground") do
                      "not shared with"
                    end
                  end
                  Components::Badge(
                    variant: :outline,
                    class: "text-key-foreground group-has-checked/field:border-key-foreground",
                  ) do |badge|
                    badge.inline_start_icon("huge/key-02")
                    span { key_type.name }
                  end
                end
                Components::Switch(
                  id: input_id,
                  value: key_type.id,
                  checked: @post.visible_to_key_type_ids.include?(key_type.id),
                  class: "post-form-sharing-dialog-key-type-mirror-checkbox",
                  input: {
                    data: {
                      checkbox_mirror_target: "mirror",
                      checkbox_mirror_name: "post[visible_to_key_type_ids][]",
                      post_form_sharing_key_type_defaults_target: "keyTypeInput",
                      action: %w[
                        checkbox-mirror#sync
                        change->post-form-sharing-key-type-defaults#update
                      ],
                    },
                  },
                )
              end
            end
            card.content do
              if world_keys.any?
                Components::ItemGroup(class: "gap-0") do |item_group|
                  world_keys.each do |world_key|
                    recipient = world_key.recipient!
                    item_group.item(size: :xs, class: "post-form-sharing-dialog-recipient-item") do |item|
                      item.content do |content|
                        content.title do
                          recipient.name
                        end
                      end
                      item.actions do
                        sharing_toggle_group(world_key:)
                      end
                    end
                  end
                end
              else
                p(class: "text-xs text-muted-foreground text-center") do
                  "no friends with this key type"
                end
              end
            end
          end
        end
      end
    end
  end

  sig { params(world_key: WorldKey).returns(String) }
  def recipient_sharing_selection(world_key)
    recipient_id = world_key.recipient_id
    if @post.hidden_from_user_ids.include?(recipient_id)
      return "hidden"
    end
    unless @post.visible_to_key_type_ids.include?(world_key.type_id) ||
        @post.visible_to_user_ids.include?(recipient_id)
      return "hidden"
    end
    if @delivered_notification_recipient_ids.include?(recipient_id) ||
        (@post.user_ids_to_notify.include?(recipient_id) && world_key.muted_post_type_ids.exclude?(@post.type_id))
      "notify"
    else
      "shared"
    end
  end

  sig { params(world_key: WorldKey).void }
  def sharing_toggle_group(world_key:)
    recipient = world_key.recipient!
    delivered = @delivered_notification_recipient_ids.include?(recipient.id)

    Components::ToggleGroup(
      size: :sm,
      variant: :outline,
      required: true,
      spacing: 0,
      selected: recipient_sharing_selection(world_key),
      data: {
        notification_delivered: ("" if delivered),
        post_form_recipient_controls_target: "recipientControls",
        post_form_recipient_controls_recipient_id: recipient.id,
        post_form_recipient_controls_key_type_id: world_key.type_id,
        post_form_recipient_controls_muted_post_type_ids: world_key.muted_post_type_ids.presence&.to_json,
        post_form_sharing_key_type_defaults_target: "recipientControls",
        post_form_sharing_notification_defaults_target: "recipientControl",
        action: token_list(
          "toggle-group:change->post-form-recipient-controls#sync",
          "toggle-group:change->post-draft#save" => can_save_draft?,
        ),
      },
    ) do |toggle_group|
      sharing_toggle_group_item(
        toggle_group:,
        value: "hidden",
        icon: "huge/view-off",
        description: "hidden from #{recipient.name}",
      )
      sharing_toggle_group_item(
        toggle_group:,
        value: "shared",
        icon: "huge/view",
        description: "shared with #{recipient.name} without a notification",
        disabled: delivered,
      )
      sharing_toggle_group_item(
        toggle_group:,
        value: "notify",
        icon: delivered ? "huge/phone-check" : "huge/bell-ring",
        description:
          if delivered
            "notification sent to #{recipient.name}"
          else
            "shared with #{recipient.name} with a notification"
          end,
        disabled: !delivered && world_key.muted_post_type_ids.include?(@post.type_id),
      )
    end
  end

  sig do
    params(
      toggle_group: Components::ToggleGroup,
      value: String,
      icon: String,
      description: String,
      disabled: T::Boolean,
    ).void
  end
  def sharing_toggle_group_item(toggle_group:, value:, icon:, description:, disabled: false)
    toggle_group.item(
      value:,
      disabled:,
      data: {
        controller: "tooltip",
        tooltip_content_value: description,
      },
      aria: {
        label: description,
      },
    ) do
      Icon(icon)
    end
  end
end
