# typed: strict
# frozen_string_literal: true

class Components::Select::Content < Components::Base
  include Slot

  register_element :el_options
  register_element :el_option

  # == Configuration ==

  ANCHOR_VALUES = [ :top, :right, :bottom, :left, :start, :end ].freeze

  # == Initialization ==

  sig do
    params(
      select: Components::Select,
      anchor: T.any(Symbol, T::Array[Symbol]),
      anchor_strategy: T.nilable(Symbol),
      attributes: T.untyped,
    ).void
  end
  def initialize(
    select,
    anchor: :bottom,
    anchor_strategy: nil,
    **attributes
  )
    if (Array.wrap(anchor) - ANCHOR_VALUES).any?
      raise InvalidParameter.new(parameter: :anchor, value: anchor)
    end

    super(**attributes)
    @select = select
    @anchor = anchor
    @anchor_strategy = anchor_strategy
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    el_options(
      popover: true,
      anchor: anchor_property,
      anchor_strategy: @anchor_strategy,
      **mix(
        {
          class: "select-content",
          data: {
            slot: "select-content",
          },
        },
        @attributes,
      ),
      &content
    )
  end

  # == Interface ==

  sig { params(value: String, disabled: T::Boolean, attributes: T.untyped, content: T.proc.void).void }
  def item(value:, disabled: false, **attributes, &content)
    @select.selected_item_block = content if @select.value == value
    option(value:, disabled:, attributes:, &content)
  end

  sig { params(disabled: T::Boolean, attributes: T.untyped).void }
  def blank_item(disabled: false, **attributes)
    option(value: "", disabled:, attributes:, &@select.placeholder_block)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def group(**attributes, &content)
    slot("select-group", **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def label(**attributes, &content)
    slot("select-label", **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def separator(**attributes, &content)
    slot("select-separator", **attributes, &content)
  end

  private

  # == Helpers ==

  sig { returns(T.nilable(String)) }
  def anchor_property
    if (values = Array.wrap(@anchor).presence)
      values.join(" ")
    end
  end

  sig do
    params(
      value: String,
      disabled: T::Boolean,
      attributes: T.untyped,
      content: T.nilable(T.proc.void),
    ).void
  end
  def option(value:, disabled:, attributes:, &content)
    # Elements clones every child of el-option into the trigger. Keep the tick outside.
    slot("select-item", **mix({ data: { disabled: (true if disabled) } }, attributes)) do
      el_option(
        value:,
        disabled:,
        class: "select-item-text",
        aria: { selected: (@select.value.to_s == value).to_s },
        &content
      )
      span(class: "select-item-indicator") do
        Icon("huge/tick-02")
      end
    end
  end
end
