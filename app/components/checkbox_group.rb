# typed: strict
# frozen_string_literal: true

class Components::CheckboxGroup < Components::FieldGroup
  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    Components::FieldGroup(
      **mix(
        {
          data: {
            slot: "checkbox-group",
          },
        },
        @attributes,
      ),
    ) do
      yield
    end
  end

  # == Interface ==

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def field_label(**attributes, &content)
    render Components::FieldLabel.new(**attributes, &content)
  end

  sig do
    params(
      orientation: Symbol,
      invalid: T::Boolean,
      attributes: T.untyped,
      content: T.nilable(T.proc.params(component: Components::Field).void),
    ).void
  end
  def field(
    orientation: :horizontal,
    invalid: false,
    **attributes,
    &content
  )
    render Components::Field.new(orientation:, invalid:, **attributes, &content)
  end
end
