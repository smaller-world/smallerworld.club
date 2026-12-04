# typed: strict
# frozen_string_literal: true

class Components::PostTypeForm < Components::Base
  # == Initialization ==

  sig do
    params(
      post_type: PostType,
      return_url: T.nilable(String),
      attributes: T.untyped,
    ).void
  end
  def initialize(post_type:, return_url: nil, **attributes)
    super(**attributes)
    @post_type = post_type
    @return_url = return_url

    @world = T.let(@post_type.world!, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @post_type,
      action:,
      vibrate_on_submit: true,
    ) do |form|
      if (return_url = @return_url)
        input(type: "hidden", name: "return_to", value: return_url)
      end

      form.wrapped(
        form.field(:name).text(
          placeholder: @post_type.name.presence || "journal entry",
          required: true,
        ),
        label: "what's this post type called?",
      )

      form.submit do |button|
        if @post_type.new_record?
          button.inline_start_icon("huge/plus-sign-square")
          span { "create post type" }
        else
          button.inline_start_icon("huge/floppy-disk")
          span { "save changes" }
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(Object) }
  def action
    @post_type.new_record? ? [ @world, @post_type ] : @post_type
  end
end
