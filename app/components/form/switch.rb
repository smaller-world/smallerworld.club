# typed: strict
# frozen_string_literal: true

class Components::Form
  class Switch < Superform::Rails::Components::Checkbox
    # == Template ==

    sig { override.void }
    def view_template
      switch_attributes = attributes
      if boolean?
        # Rails convention: hidden input ensures a value is sent even when unchecked
        input(
          type: :hidden,
          name: switch_attributes[:name],
          value: "0",
          form: switch_attributes.fetch(:form) { switch_attributes.dig(:input, :form) },
          disabled: switch_attributes[:disabled],
        )
        default_value = "1"
      elsif collection?
        default_value = dom.value
      end
      value = case field_value = switch_attributes.fetch(:value, default_value)
      when true then ""
      when false then nil
      else field_value&.to_s
      end
      Components::Switch(**switch_attributes, value:)
    end

    protected

    # == Helpers ==

    sig { override.returns(T::Hash[Symbol, T.untyped]) }
    def field_attributes
      { **super, invalid: field.invalid? }
    end
  end
end
