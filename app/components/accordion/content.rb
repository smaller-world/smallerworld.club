# typed: strict
# frozen_string_literal: true

class Components::Accordion::Content < Components::Base
  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(:div, class: "accordion-content", data: { slot: "accordion-content" }, &content)
  end
end
