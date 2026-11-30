# typed: strict
# frozen_string_literal: true

class Components::FieldLabel < Components::Base
  # == Component ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    Components::Label(**mix(
      {
        class: "field-label group/field-label peer/field-label",
        data: {
          slot!: "field-label",
        },
      },
      @attributes,
    )) do
      yield
    end
  end

  # == Interface ==

  sig do
    params(
      orientation: Symbol,
      invalid: T::Boolean,
      attributes: T.untyped,
      content: T.nilable(T.proc.params(component: Components::Field).void),
    ).void
  end
  def field(
    orientation: :vertical,
    invalid: false,
    **attributes,
    &content
  )
    render Components::Field.new(orientation:, invalid:, **attributes, &content)
  end
end
