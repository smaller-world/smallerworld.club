# typed: strict
# frozen_string_literal: true

class Views::WorldKeyGrants::Show < Views::Base
  # == Initialization ==

  sig do
    params(
      world: World,
      form: T.any(Components::AcceptWorldKeyGrantForm, Components::SaveWorldKeyGrantForm),
    ).void
  end
  def initialize(world:, form:)
    super()
    @world = world
    @form = form
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title:) do |app_layout|
      app_layout.page_container(class: "max-w-sm") do
        span(class: "text-lg font-semibold text-center") do
          "you've been invited to:"
        end
        div(class: "world-icon-container self-center") do
          image_tag(@world.page_icon_variant, class: "world-icon")
          span(class: "world-icon-label") do
            @world.name
          end
        end

        render @form
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(String) }
  def page_title
    if hotwire_native_app?
      "you're invited!"
    else
      "you're invited to #{@world.name}"
    end
  end
end
