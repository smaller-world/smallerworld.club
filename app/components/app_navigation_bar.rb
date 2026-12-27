# typed: strict
# frozen_string_literal: true

class Components::AppNavigationBar < Components::Base
  # == Template ==

  sig { override.params(content: T.proc.params(navigation_bar: Components::AppNavigationBar).void).void }
  def view_template(&content)
    root_element(:section, class: "app-navigation-bar", hidden: hotwire_native_app?) do
      yield(self)
    end
  end

  # == Methods ==

  sig { override.params(args: T.untyped, variant: Symbol, attributes: T.untyped).void }
  def button_back_to(*args, variant: :ghost, **attributes)
    super
  end

  sig do
    override.params(
      args: T.untyped,
      variant: Symbol,
      icon: T.nilable(String),
      icon_class: T.nilable(String),
      attributes: T.untyped,
      content: T.nilable(T.proc.params(component: Components::Button).void),
    ).void
  end
  def button_link_to(*args, variant: :ghost, icon: nil, icon_class: nil, **attributes, &content)
    super
  end
end
