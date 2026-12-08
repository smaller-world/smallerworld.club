# typed: strict
# frozen_string_literal: true

class Components::Accordion::Trigger < Components::Base
  # == Initialization ==

  sig { params(disabled: T::Boolean, attributes: T.untyped).void }
  def initialize(disabled: false, **attributes)
    super(**attributes)
    @disabled = disabled
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(
      :summary,
      class: "accordion-trigger",
      tabindex: (-1 if @disabled),
      aria: { disabled: ("true" if @disabled) },
      data: {
        slot: "accordion-trigger",
        accordion_target: "trigger",
        action: [ "click->accordion#activate", "keydown->accordion#navigate" ],
      },
    ) do
      render(&content)
      Icon(
        "huge/arrow-down-01",
        data: {
          slot: "accordion-trigger-icon",
          direction: "down",
        },
        aria: {
          hidden: "true",
        },
      )
      Icon(
        "huge/arrow-up-01",
        data: {
          slot: "accordion-trigger-icon",
          direction: "up",
        },
        aria: {
          hidden: "true",
        },
      )
    end
  end
end
