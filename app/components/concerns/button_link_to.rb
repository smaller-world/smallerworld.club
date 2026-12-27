# typed: strict
# frozen_string_literal: true

module ButtonLinkTo
  extend T::Sig
  extend T::Helpers

  requires_ancestor { Phlex::HTML }

  include Phlex::Rails::Helpers::Routes
  include Phlex::Rails::Helpers::URLFor
  include PhlexIcons

  # == Methods ==

  sig do
    params(
      args: T.untyped,
      icon: T.nilable(String),
      icon_class: T.nilable(String),
      attributes: T.untyped,
      content: T.nilable(T.proc.params(component: Components::Button).void),
    ).void
  end
  def button_link_to(*args, icon: nil, icon_class: nil, **attributes, &content)
    if args.size > 1
      label, target = args
    else
      target = args.first
    end

    Components::Button(
      element: :a,
      href: url_for(target),
      variant: :link,
      **attributes,
    ) do |button|
      if icon.present?
        if label || content
          button.inline_start_icon(icon, class: icon_class)
        else
          Icon(icon, class: icon_class)
        end
        if content
          yield(button)
        elsif label
          span { label }
        end
      elsif content
        yield(button)
      else
        plain(label)
      end
    end
  end
end
