# typed: strict
# frozen_string_literal: true

class Components::RadioGroup < Components::Base
  # == Initialization ==

  sig do
    params(
      toggleable: T::Boolean,
      invalid: T::Boolean,
      attributes: T.untyped,
    ).void
  end
  def initialize(toggleable: false, invalid: false, **attributes)
    super(**attributes)
    @toggleable = toggleable
    @invalid = invalid
  end

  # == Template ==

  sig { override.params(block: T.proc.void).void }
  def view_template(&block)
    root_element(
      :div,
      class: "radio-group",
      data: {
        slot: "radio-group",
      },
      &block
    )
  end

  # == Interface ==

  sig do
    params(
      value: String,
      invalid: T::Boolean,
      disabled: T::Boolean,
      readonly: T::Boolean,
      required: T::Boolean,
      checked: T::Boolean,
      toggleable: T::Boolean,
      input: T::Hash[Symbol, T.untyped],
      attributes: T.untyped,
    ).void
  end
  def item(
    value:,
    invalid: false,
    disabled: false,
    readonly: false,
    required: false,
    checked: false,
    toggleable: toggleable?,
    input: {},
    **attributes
  )
    render Item.new(
      value:,
      invalid:,
      disabled:,
      readonly:,
      required:,
      checked:,
      toggleable:,
      input:,
      **attributes,
    )
  end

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
    Components::Field(orientation:, invalid:, **attributes, &content)
  end

  sig { returns(T::Boolean) }
  def toggleable?
    @toggleable
  end
end
