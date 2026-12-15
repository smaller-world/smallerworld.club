# typed: strict
# frozen_string_literal: true

class Components::WorldKeyTypesReviewForm < Components::Base
  # == Initialization ==

  sig { params(review: WorldKeyTypesReview, attributes: T.untyped).void }
  def initialize(review:, **attributes)
    super(**attributes)
    @review = review
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @review,
      id: "world_key_types_review_form",
      action: world_key_types_review_path(@review.world),
      method: :put,
    ) do |form|
      form.error_for(:base)
      key_choices(form)
      form.label_for(:share_past_posts_with_all_key_types) do |label|
        label.field(orientation: :horizontal) do |field|
          field.content do
            field.title do
              "share existing posts with all future friends?"
            end
            field.description do
              "past posts will be shared with all key types"
            end
          end
          form.Field(:share_past_posts_with_all_key_types).switch
        end
      end
      form.submit do |button|
        button.inline_start_icon("huge/floppy-disk")
        span { "save key types" }
      end
    end
  end

  private

  # == Helpers ==

  sig { params(form: Components::Form[WorldKeyTypesReview]).void }
  def key_choices(form)
    key_types = @review.world.key_types.alphabetical.to_a
    Components::FieldSet(class: "gap-3") do |field_set|
      div(class: "flex justify-between items-center") do
        div do
          field_set.legend(variant: :label, class: "mb-0") do
            "organize your keys"
          end
          field_set.description do
            plain("select each friend's key type")
          end
        end
        button_link_to(
          "edit key types",
          world_key_types_path(@review.world),
          variant: :secondary,
          icon: "huge/edit-02",
          size: :xs,
          data: {
            controller: "return-to-self",
          },
        )
      end
      form.error_for(:keys_attributes)
      Components::ItemGroup() do |item_group|
        form.collection(:keys, name: "keys_attributes").each_with_index do |row, index|
          world_key = T.cast(row.object, WorldKey)
          recipient = world_key.recipient!
          selected_type_id = @review.selected_type_id_for(world_key)
          item_group.item(variant: :muted, size: :sm, class: "flex-nowrap gap-2") do |item|
            row.Field(:id).hidden
            row.Field(:preserve_historical_access).hidden(value: "1")
            item.content(class: "min-w-0") do |item_content|
              item_content.title do
                recipient.name
              end
            end
            row.Field(:type_id).select(
              key_types,
              value: selected_type_id,
              required: true,
            ) do |select|
              select.with_trigger(
                size: :sm,
                aria: {
                  label: "key type for #{recipient.name}",
                },
              ) do
                "select a key type"
              end
              select.with_content(class: "w-fit") do |select_content|
                select_content.group do
                  key_types.each do |key_type|
                    select_content.item(
                      value: key_type.id,
                      class: "[--accent-foreground:var(--key-foreground)]",
                    ) do
                      div(
                        class: "flex items-center gap-1.5 text-key-foreground",
                        data: {
                          key_color: key_type.color,
                        },
                      ) do
                        Icon("huge/key-02", aria: { hidden: "true" })
                        span { key_type.name }
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end
