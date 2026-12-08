# typed: strict
# frozen_string_literal: true

class Components::Switch < Components::Input
  include DeleteFrom

  # == Configuration ==

  SIZES = [ :default, :sm ].freeze

  # == Initialization ==

  sig do
    params(
      value: T.nilable(String),
      invalid: T::Boolean,
      disabled: T::Boolean,
      readonly: T::Boolean,
      required: T::Boolean,
      checked: T::Boolean,
      size: Symbol,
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
    size: :default,
    input: {},
    **attributes
  )
    unless size.in?(SIZES)
      raise InvalidParameter.new(parameter: :size, value: size)
    end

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
    @size = size
  end

  # == Template ==

  sig { override.void }
  def view_template
    span(
      class: "contents",
      data: {
        controller: "checkable-proxy",
        action: "keydown.space->checkable-proxy#preventScroll keyup.space->checkable-proxy#activate keydown.enter->checkable-proxy#submitOrActivate",
        checkable_proxy_intercept_enter_value: "false",
      },
    ) do
      root_element(
        :span,
        role: "switch",
        tabindex: @disabled ? -1 : 0,
        class: "switch group/switch peer",
        data: {
          checkable_proxy_target: "control",
          slot: "switch",
          size: @size,
          checked: ("" if @checked),
          unchecked: ("" unless @checked),
          disabled: ("" if @disabled),
          readonly: ("" if @readonly),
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
        span(class: "switch-thumb", data: { slot: "switch-thumb" })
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
