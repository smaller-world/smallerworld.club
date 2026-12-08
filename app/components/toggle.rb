# typed: strict
# frozen_string_literal: true

class Components::Toggle < Components::Input
  include DeleteFrom

  # == Initialization ==

  sig do
    params(
      invalid: T::Boolean,
      value: T.nilable(String),
      disabled: T::Boolean,
      pressed: T::Boolean,
      variant: Symbol,
      size: Symbol,
      input: T::Hash[Symbol, T.untyped],
      attributes: T.untyped,
    ).void
  end
  def initialize(
    invalid: false,
    value: nil,
    disabled: false,
    pressed: false,
    variant: :default,
    size: :default,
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
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    span(
      class: "contents",
      data: {
        controller: "toggle",
        action: "reset@document->toggle#reset",
      },
    ) do
      root_element(
        :button,
        type: :button,
        value: @value,
        disabled: @disabled,
        class: "toggle group/toggle",
        data: {
          slot: "toggle",
          variant: @variant,
          size: @size,
          disabled: ("" if @disabled),
          toggle_target: "button",
          action: "click->toggle#activate",
        },
        aria: {
          pressed: @pressed.to_s,
          invalid: ("true" if @invalid),
        },
        &content
      )
      input(
        **mix(
          {
            data: {
              slot: "toggle-input",
              toggle_target: "input",
              action: "change->toggle#change",
            },
          },
          @input_attributes,
        ),
        type: :checkbox,
        value: @value,
        checked: @pressed,
        disabled: @disabled,
        hidden: true,
      )
    end
  end
end
