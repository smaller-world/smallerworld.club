# typed: strict
# frozen_string_literal: true

class Components::Form
  class Toggles < Superform::Rails::Components::Base
    extend T::Generic
    include CompactMixing

    Elem = type_member { { upper: Object } }

    # == Initialization ==

    sig do
      params(
        field: Field,
        options: T.any(T::Array[[ String, Elem ]], T.all(T::Enumerable[Elem], Object)),
        multiple: T::Boolean,
        attributes: T.untyped,
      ).void
    end
    def initialize(field, options:, multiple: false, **attributes)
      super(field, **attributes)
      @field = T.let(@field, Field)
      @options = T.let(T.unsafe(options), T.all(T::Enumerable[Elem], Object))
      @multiple = multiple
    end

    # == Template ==

    sig { override.params(content: T.nilable(T.proc.params(option: Elem).void)).void }
    def view_template(&content)
      current_value = @field.value
      if !current_value.nil? && current_value.is_a?(Array) != @multiple
        raise ArgumentError, "toggles for #{@field.object.class}##{@field.key} expected #{@multiple ? 'an Array' : 'a single value'}"
      end

      name = @multiple ? dom.array_name : dom.name
      selected = @multiple ? Array(current_value).map(&:to_s) : current_value&.to_s
      group_attributes = attributes
      form = group_attributes.delete(:form)
      input(type: :hidden, name:, value: "", form:, disabled: group_attributes[:disabled])

      Components::ToggleGroup(**group_attributes, multiple: @multiple, selected:) do |toggle_group|
        Choices.from_options(@options, field: @field, component: self, type: :checkbox).each do |choice|
          toggle_group.item(value: choice.value.to_s, name:, form:) do
            if content
              yield(choice.item)
            else
              choice.item.to_s
            end
          end
        end
      end
    end

    protected

    # == Helpers ==

    sig { override.returns(T::Hash[Symbol, T.untyped]) }
    def attributes
      mix(
        { id: dom.id, aria: { label: @field.human_attribute_name.humanize(capitalize: false), invalid: ("true" if @field.invalid?) } },
        super,
      )
    end
  end
end
