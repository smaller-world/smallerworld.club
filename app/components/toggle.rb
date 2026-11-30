# typed: strict
# frozen_string_literal: true

class Components::Toggle < Components::Base
  # == Initialization ==

  sig do
    params(
      pressed: T::Boolean,
      disabled: T::Boolean,
      variant: Symbol,
      size: Symbol,
      attributes: T.untyped,
    ).void
  end
  def initialize(pressed: false, disabled: false, variant: :default, size: :default, **attributes)
    super(**attributes)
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
      class: "toggle group/toggle",
      aria: { pressed: @pressed.to_s },
      data: {
        slot: "toggle",
        controller: "toggle",
        action: "click->toggle#activate",
        pressed: ("" if @pressed),
        disabled: ("" if @disabled),
        variant: @variant,
        size: @size,
      },
      &content
    )
  end
end
