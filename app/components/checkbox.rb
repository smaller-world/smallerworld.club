# typed: strict
# frozen_string_literal: true

class Components::Checkbox < Components::Input
  include DeleteFrom

  # == Initialization ==

  sig do
    params(
      value: T.nilable(String),
      invalid: T::Boolean,
      disabled: T::Boolean,
      readonly: T::Boolean,
      required: T::Boolean,
      checked: T::Boolean,
      input: T::Hash[Symbol, T.untyped],
      attributes: T.untyped,
    ).void
  end
  def initialize(
    value: nil,
    invalid: false,
    disabled: false,
    readonly: false,
    required: false,
    checked: false,
    input: {},
    **attributes
  )
    @input_attributes = T.let(
      input.merge(delete_from(attributes, :id, :name, :form)),
      T::Hash[Symbol, T.untyped],
    )
    super(invalid:, **attributes)
    @value = value
    @disabled = disabled
    @readonly = readonly
    @required = required
    @checked = checked
  end

  # == Template ==

  sig { override.void }
  def view_template
    span(
      class: "contents",
      data: {
        controller: "checkable-proxy",
        action: [
          "keydown.space->checkable-proxy#preventScroll",
          "keyup.space->checkable-proxy#activate",
          "keydown.enter->checkable-proxy#submitOrActivate",
        ],
      },
    ) do
      root_element(
        :span,
        role: "checkbox",
        tabindex: @disabled ? -1 : 0,
        class: "checkbox group/checkbox peer",
        data: {
          slot: "checkbox",
          checked: ("" if @checked),
          unchecked: ("" unless @checked),
          disabled: ("" if @disabled),
          readonly: ("" if @readonly),
          checkable_proxy_target: "control",
          action: "click->checkable-proxy#forwardClick:prevent",
        },
        aria: {
          checked: @checked.to_s,
          disabled: ("true" if @disabled),
          readonly: ("true" if @readonly),
          required: ("true" if @required),
          invalid: ("true" if @invalid),
        },
      ) do
        span(class: "checkbox-indicator", data: { slot: "checkbox-indicator" }) do
          Icon("huge/tick-02", class: "stroke-2")
        end
      end
      input(
        **mix(
          {
            class: "visually-hidden",
            data: {
              checkable_proxy_target: "input",
            },
            aria: {
              hidden: "true",
            },
          },
          @input_attributes,
        ),
        type: :checkbox,
        value: @value,
        checked: @checked,
        disabled: @disabled,
        readonly: @readonly,
        required: @required,
        tabindex: -1,
      )
    end
  end
end
