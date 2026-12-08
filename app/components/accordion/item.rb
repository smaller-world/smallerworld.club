# typed: strict
# frozen_string_literal: true

class Components::Accordion::Item < Components::Base
  # == Initialization ==

  sig { params(open: T::Boolean, disabled: T::Boolean, attributes: T.untyped).void }
  def initialize(open: false, disabled: false, **attributes)
    super(**attributes)
    @open = open
    @disabled = disabled
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(:details, open: @open, class: "accordion-item", data: { slot: "accordion-item" }, &content)
  end

  # == Interface ==

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def trigger(**attributes, &content)
    render Components::Accordion::Trigger.new(**mix({ disabled: @disabled }, attributes), &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def content(**attributes, &content)
    render Components::Accordion::Content.new(**attributes, &content)
  end
end
