# typed: strict
# frozen_string_literal: true

class Components::FieldSeparator < Components::Base
  # == Template ==

  sig { override.params(content: T.nilable(T.proc.void)).void }
  def view_template(&content)
    root_element(
      :div,
      class: "field-separator",
      data: {
        slot: "field-separator",
        content: block_given?,
      },
    ) do
      Components::Separator(class: "absolute inset-0 top-1/2")
      if block_given?
        span(
          class: "field-separator-content", data: {
            slot: "field-separator-content",
          },
          &content
        )
      end
    end
  end
end
