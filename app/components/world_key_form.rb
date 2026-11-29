# typed: strict
# frozen_string_literal: true

class Components::WorldKeyForm < Components::Base
  # == Initialization ==

  sig do
    params(
      world_key: WorldKey,
      attributes: T.untyped,
    ).void
  end
  def initialize(world_key:, **attributes)
    super(**attributes)
    @world_key = world_key
    @recipient = T.let(@world_key.recipient!, User)
  end

  # == Component ==

  sig { override.void }
  def view_template
    Components::Form(@world_key, **mix(
      {
        class: "world-key-form",
        data: {
          controller: "mirror-selected-radio-group-item",
          mirror_selected_radio_group_item_selector_value: "[data-template=historical-access-description]",
        },
      },
      @attributes,
    )) do |form|
      Components::FieldSet() do |field_set|
        field_set.legend(variant: :label, class: "mb-0") do
          "key type"
        end
        form.Field(:type_id).radios(
          @world_key.world_key_types.alphabetical,
          class: "world-key-form-type-radio-group",
          data: {
            controller: "radio-group-dirty",
            action: "change->mirror-selected-radio-group-item#update",
          },
        ) do |choice|
          affected_posts_count = @world_key.posts_to_preserve_access_for(new_type_id: choice.item.id).count
          div(class: "flex items-center gap-1") do
            choice.label(
              class: "text-key-foreground cursor-pointer has-data-checked:border-key-foreground",
              data: {
                mirror_selected_radio_group_item_target: "item",
                key_color: choice.item.color,
              },
            ) do
              Components::Field(orientation: :horizontal, invalid: form.invalid?(:type)) do |field|
                Icon("huge/key-02", class: "size-4")
                field.content do
                  field.title(class: "text-xs text-center text-balance") do
                    choice.item.name
                  end
                end
                choice.input(invalid: form.invalid?(:type), data: {
                  has_affected_posts: ("" if affected_posts_count.positive?),
                })
              end
              template(data: { template: "historical-access-description" }) do
                plain("keeps access to ")
                plain(affected_posts_count.to_s)
                plain(" posts that aren't currently visible to ")
                span(class: "text-key-foreground", data: { key_color: choice.item.color }) do
                  choice.item.name
                end
              end
            end
            button_link_to(
              "edit",
              [ :edit, choice.item ],
              size: :sm,
              class: "text-muted-foreground",
              data: {
                controller: "return-to-self",
              },
            )
          end
        end
        form.error_for(:type)
      end

      Components::Field(
        orientation: :horizontal,
        class: "world-key-form-preserve-historical-access-field",
      ) do |field|
        form.Field(:preserve_historical_access).checkbox
        field.content do
          form.label_for(:preserve_historical_access) do |field_label|
            "keep #{@recipient.name}'s access to previous posts?"
          end
          field.description(data: { mirror_selected_radio_group_item_target: "mirror" })
        end
      end

      form.submit do |button|
        button.inline_start_icon("huge/floppy-disk")
        span { "save changes" }
      end
    end
  end
end
