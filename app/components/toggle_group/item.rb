# typed: strict
# frozen_string_literal: true

class Components::ToggleGroup::Item < Components::Input
  include DeleteFrom

  # == Initialization ==

  sig do
    params(
      value: T.nilable(String),
      invalid: T::Boolean,
      disabled: T::Boolean,
      pressed: T::Boolean,
      variant: Symbol,
      size: Symbol,
      spacing: Integer,
      input: T::Hash[Symbol, T.untyped],
      attributes: T.untyped,
    ).void
  end
  def initialize(
    value:,
    invalid: false,
    disabled: false,
    pressed: false,
    variant: :default,
    size: :default,
    spacing: 2,
    input: {},
    **attributes
  )
    @input_attributes = T.let(
      delete_from(attributes, :id, :name, :required, :form).merge(input),
      T::Hash[Symbol, T.untyped],
    )
    super(invalid:, **attributes)
    @value = value
    @disabled = disabled
    @pressed = pressed
    @variant = variant
    @size = size
    @spacing = spacing
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    span(class: "contents group/toggle-group-item") do
      root_element(
        :button,
        type: :button,
        disabled: @disabled,
        value: @value,
        class: "toggle group/toggle toggle-group-item",
        data: {
          slot: "toggle-group-item",
          toggle_group_target: "item",
          spacing: @spacing,
          pressed: ("" if @pressed),
          disabled: ("" if @disabled),
          variant: @variant,
          size: @size,
        },
        aria: {
          pressed: @pressed.to_s,
          disabled: @disabled.to_s,
          invalid: ("true" if @invalid),
        },
        &content
      )
      input(
        type: :checkbox,
        hidden: true,
        value: @value,
        checked: @pressed,
        disabled: @disabled,
        **mix(
          {
            data: {
              slot: "toggle-input",
              toggle_group_target: "input",
              action: "input->toggle-group#update change->toggle-group#update",
            },
          },
          @input_attributes,
        ),
      )
    end
  end
end
