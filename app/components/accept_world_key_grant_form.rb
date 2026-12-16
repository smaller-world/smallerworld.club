# typed: strict
# frozen_string_literal: true

class Components::AcceptWorldKeyGrantForm < Components::Base
  # == Initialization ==

  sig do
    params(verified_grant: VerifiedWorldKeyGrant, world_key: WorldKey, attributes: T.untyped).void
  end
  def initialize(verified_grant:, world_key:, **attributes)
    super(**attributes)
    @verified_grant = verified_grant
    @world_key = world_key

    @world = T.let(world_key.world!, World)
    @post_types = T.let(@world.post_types.chronological.to_a, T::Array[PostType])
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @world_key,
      id: "accept_world_key_grant_form",
      action: accept_world_key_grant_path(grant_message: @verified_grant.grant_message),
      method: :post,
      **@attributes,
    ) do |form|
      if @post_types.any?
        Components::Card(size: :sm) do |card|
          card.content do
            Components::FieldSet(class: "gap-2") do |field_set|
              field_set.legend(class: "text-center font-heading mb-2") do
                plain("notify me")
                whitespace
                span(class: "font-normal") { "when there's a new" }
              end
              form.Field(:subscribed_post_type_ids).checkboxes(
                @post_types,
                class: "flex flex-row flex-wrap justify-center gap-2",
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
          end
          card.footer do
            submit_button(form:)
          end
        end
      else
        form.Field(:subscribed_post_type_ids).checkboxes([])
        submit_button(form:)
      end
    end
  end

  private

  # == Helpers ==

  sig { params(form: Components::Form[WorldKey]).returns(T.untyped) }
  def submit_button(form:)
    form.submit(size: :lg, class: "mx-auto") do |button|
      button.inline_start_icon("huge/door-01")
      span { "enter #{@world_key.world!.name}" }
    end
  end
end
