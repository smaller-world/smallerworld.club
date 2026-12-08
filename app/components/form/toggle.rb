# typed: strict
# frozen_string_literal: true

class Components::Form
  class Toggle < Superform::Rails::Components::Field
    # == Template ==

    sig { override.params(content: T.nilable(T.proc.void)).void }
    def view_template(&content)
      toggle_attributes = attributes
      input(
        type: :hidden,
        name: toggle_attributes[:name],
        value: "0",
        form: toggle_attributes.dig(:input, :form) || toggle_attributes.fetch(:form),
        disabled: toggle_attributes[:disabled],
      )
      Components::Toggle(**toggle_attributes) do
        if content
          yield
        else
          plain(field.human_attribute_name.humanize(capitalize: false))
        end
      end
    end

    protected

    # == Helpers ==

    sig { override.returns(T::Hash[Symbol, T.untyped]) }
    def field_attributes
      {
        **super,
        value: "1",
        pressed: ActiveModel::Type::Boolean.new.cast(field.value) == true,
        invalid: field.invalid?,
      }
    end
  end
end
