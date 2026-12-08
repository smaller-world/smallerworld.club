# typed: strict
# frozen_string_literal: true

class Components::Form
  class Checkbox < Superform::Rails::Components::Checkbox
    # == Template ==

    sig { override.void }
    def view_template
      checkbox_attributes = attributes
      if boolean?
        # Rails convention: hidden input ensures a value is sent even when unchecked
        input(
          type: :hidden,
          name: checkbox_attributes[:name],
          value: "0",
          form: checkbox_attributes.fetch(:form) { checkbox_attributes.dig(:input, :form) },
          disabled: checkbox_attributes[:disabled],
        )
        default_value = "1"
      elsif collection?
        default_value = dom.value
      end
      value = case field_value = checkbox_attributes.fetch(:value, default_value)
      when true then ""
      when false then nil
      else field_value&.to_s
      end
      Components::Checkbox(**checkbox_attributes, value:)
    end

    protected

    # == Helpers ==

    sig { override.returns(T::Hash[Symbol, T.untyped]) }
    def field_attributes
      { **super, invalid: field.invalid? }
    end
  end
end
