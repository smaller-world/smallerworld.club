# typed: strict
# frozen_string_literal: true

class Components::DropdownMenu < Components::Base
  register_element :el_dropdown

  # == Configuration ==

  ITEM_VARIANTS = [ :default, :destructive ].freeze

  # == Initialization ==

  sig { params(attributes: T.untyped).void }
  def initialize(**attributes)
    super(**attributes)
    @trigger_block = T.let(nil, T.nilable(T.proc.void))
    @content_block = T.let(nil, T.nilable(T.proc.void))
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    vanish(&content)
    trigger_block = @trigger_block or raise "Missing trigger"
    content_block = @content_block or raise "Missing content"

    root_element(
      :el_dropdown,
      class: "dropdown-menu group/dropdown-menu",
      data: {
        slot: "dropdown-menu",
        controller: "dropdown-menu",
        action: "turbo:before-cache@document->dropdown-menu#closeImmediately",
      },
    ) do
      trigger_block.call
      content_block.call
    end
  end

  # == Interface ==

  sig do
    params(
      variant: Symbol,
      size: Symbol,
      attributes: T.untyped,
      content: T.proc.params(button: Components::Button).void,
    ).void
  end
  def with_trigger_button(
    variant: :default,
    size: :default,
    **attributes,
    &content
  )
    @trigger_block = ->() {
      render Components::Button.new(
        variant:,
        size:,
        **attributes,
        &content
      )
    }
  end

  sig do
    params(
      variant: Symbol,
      attributes: T.untyped,
      content: T.proc.params(button: Components::Button).void,
    ).void
  end
  def with_trigger_badge(variant: :default, **attributes, &content)
    @trigger_block = ->() {
      render Components::Badge.new(element: :button, variant:, **attributes, &content)
    }
  end

  sig do
    params(
      anchor: T.any(Symbol, T::Array[Symbol]),
      anchor_strategy: T.nilable(Symbol),
      open: T::Boolean,
      attributes: T.untyped,
      content: T.proc.params(content: Components::DropdownMenu::Content).void,
    ).void
  end
  def with_content(
    anchor: [ :bottom, :start ],
    anchor_strategy: nil,
    open: false,
    **attributes,
    &content
  )
    @content_block = ->() {
      render Components::DropdownMenu::Content.new(
        anchor:,
        anchor_strategy:,
        open:,
        **attributes,
        &content
      )
    }
  end
end
