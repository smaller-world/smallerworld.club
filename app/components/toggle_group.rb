# typed: strict
# frozen_string_literal: true

class Components::ToggleGroup < Components::Base
  # == Initialization ==

  sig do
    params(
      multiple: T::Boolean,
      selected: T.nilable(T.any(String, T::Array[String])),
      disabled: T::Boolean,
      required: T::Boolean,
      variant: T.nilable(Symbol),
      size: T.nilable(Symbol),
      spacing: Integer,
      orientation: Symbol,
      attributes: T.untyped,
    ).void
  end
  def initialize(
    multiple: false,
    selected: nil,
    disabled: false,
    required: false,
    variant: nil,
    size: nil,
    spacing: 2,
    orientation: :horizontal,
    **attributes
  )
    super(**attributes)
    if selected && (multiple != selected.is_a?(Array))
      raise InvalidParameter.new(parameter: :selected, value: selected)
    end
    unless [ :horizontal, :vertical ].include?(orientation)
      raise InvalidParameter.new(parameter: :orientation, value: orientation)
    end
    @multiple = multiple
    @selected = T.let(Array(selected), T::Array[String])
    @disabled = disabled
    @required = required
    @variant = variant
    @size = size
    @spacing = spacing
    @orientation = orientation

    @values = T.let(Set.new, T::Set[String])
    @has_tab_stop = T.let(false, T::Boolean)
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(
      :div,
      role: :group,
      class: "toggle-group group/toggle-group",
      style: "--gap: #{@spacing};",
      aria: {
        orientation: @orientation,
      },
      data: {
        slot: "toggle-group",
        variant: @variant,
        size: @size,
        spacing: @spacing,
        orientation: @orientation,
        multiple: ("" if @multiple),
        required: ("" if @required),
        disabled: ("" if @disabled),
        controller: "toggle-group",
        action: [
          "click->toggle-group#activate",
          "focusin->toggle-group#trackFocus",
          "keydown->toggle-group#navigate",
          "turbo:morph-element->toggle-group#reconcile:self",
          "reset@document->toggle-group#reset",
        ],
      },
      &content
    )
  end

  # == Interface ==

  sig do
    params(
      value: String,
      invalid: T::Boolean,
      disabled: T::Boolean,
      variant: Symbol,
      size: Symbol,
      attributes: T.untyped,
      content: T.proc.params(component: Components::ToggleGroup::Item).void,
    ).void
  end
  def item(
    value:,
    invalid: false,
    disabled: @disabled,
    variant: :default,
    size: :default,
    **attributes,
    &content
  )
    unless @values.add?(value)
      raise InvalidParameter.new(parameter: :value, value:)
    end

    tab_stop = !disabled && !@has_tab_stop
    @has_tab_stop ||= tab_stop
    render Item.new(
      value:,
      invalid:,
      spacing: @spacing,
      pressed: @selected.include?(value),
      disabled:,
      variant: @variant || variant,
      size: @size || size,
      tabindex: tab_stop ? 0 : -1,
      **attributes,
      &content
    )
  end
end
