# typed: strict
# frozen_string_literal: true

class Components::Dialog < Components::Base
  register_element :el_dialog

  # == Initialization ==

  sig do
    params(
      open: T::Boolean,
      disable_dismissal: T::Boolean,
      attributes: T.untyped,
    ).void
  end
  def initialize(open: false, disable_dismissal: false, **attributes)
    super(**attributes)
    @open = open
    @disable_dismissal = disable_dismissal

    @trigger_block = T.let(nil, T.nilable(T.proc.void))
    @content_block = T.let(nil, T.nilable(T.proc.void))
  end

  # == Template ==

  sig { override.params(content: T.proc.bind(T.self_type).void).void }
  def view_template(&content)
    vanish(&content)
    content_block = @content_block or raise "Missing content"

    el_dialog(open: @open, **mix(
      {
        class: "dialog",
        data: {
          controller: "dialog",
          action: token_list(
            "turbo:click->dialog#visitAfterClose" => !@disable_dismissal,
            "turbo:before-cache@document->dialog#closeImmediately" => !@disable_dismissal,
            "cancel->dialog#preventCancellation" => @disable_dismissal,
          ),
        },
      },
      @attributes,
    )) do
      @trigger_block&.call
      content_block.call
    end
  end

  # == Interface ==

  sig do
    params(
      variant: Symbol,
      size: Symbol,
      invalid: T::Boolean,
      attributes: T.untyped,
      content: T.proc.params(button: Components::Button).void,
    ).void
  end
  def with_trigger_button(
    variant: :default,
    size: :default,
    invalid: false,
    **attributes,
    &content
  )
    @trigger_block = ->() {
      render Components::Button.new(
        type: :button,
        variant:,
        size:,
        invalid:,
        **mix(
          {
            data: {
              action: "dialog#open",
            },
          },
          attributes,
        ),
        &content
      )
    }
  end

  sig { params(block: T.proc.void).void }
  def with_trigger(&block)
    @trigger_block = block
  end

  sig do
    params(
      show_close_button: T::Boolean,
      attributes: T.untyped,
      content: T.proc.params(content: Components::Dialog::Content).void,
    ).void
  end
  def with_content(show_close_button: !@disable_dismissal, **attributes, &content)
    @content_block = ->() {
      render Components::Dialog::Content.new(
        show_close_button:,
        **attributes,
        &content
      )
    }
  end
end
