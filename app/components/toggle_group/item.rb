# typed: strict
# frozen_string_literal: true

class Components::ToggleGroup::Item < Components::Base
  # == Initialization ==

  sig do
    params(
      value: String,
      spacing: Integer,
      pressed: T::Boolean,
      disabled: T::Boolean,
      variant: Symbol,
      size: Symbol,
      attributes: T.untyped,
    ).void
  end
  def initialize(value:, spacing:, pressed:, disabled:, variant:, size:, **attributes)
    super(**attributes)
    @value = value
    @spacing = spacing
    @pressed = pressed
    @disabled = disabled
    @variant = variant
    @size = size
  end

  # == Component ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(
      :button,
      type: :button,
      disabled: @disabled,
      value: @value,
      class: "toggle group/toggle toggle-group-item",
      aria: { pressed: @pressed.to_s, disabled: @disabled.to_s },
      data: {
        slot: "toggle-group-item",
        toggle_group_target: "item",
        spacing: @spacing,
        pressed: ("" if @pressed),
        disabled: ("" if @disabled),
        variant: @variant,
        size: @size,
      },
      &content
    )
  end
end
