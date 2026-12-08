# typed: strict
# frozen_string_literal: true

class Components::FieldSet < Components::Base
  # == Configuration ==

  LEGEND_VARIANTS = [ :legend, :label ].freeze

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(
      :fieldset,
      class: "field-set",
      data: {
        slot: "field-set",
      },
      &content
    )
  end

  sig do
    params(variant: Symbol, attributes: T.untyped, content: T.proc.void).void
  end
  def legend(variant: :legend, **attributes, &content)
    unless variant.in?(LEGEND_VARIANTS)
      raise InvalidParameter.new(parameter: :variant, value: variant)
    end

    super(
      **mix(
        {
          class: "field-legend",
          data: {
            slot: "field-legend",
            variant:,
          },
        },
        attributes,
      ),
      &content
    )
  end

  sig { params(attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def description(**attributes, &content)
    p(
      **mix(
        {
          class: "field-description",
          data: {
            slot: "field-description",
          },
        },
        attributes,
      ),
      &content
    )
  end

  sig do
    params(
      attributes: T.untyped,
      content: T.proc.params(component: Components::FieldGroup).void,
    ).void
  end
  def group(**attributes, &content)
    render Components::FieldGroup.new(**attributes, &content)
  end
end
