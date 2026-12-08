# typed: strict
# frozen_string_literal: true

class Components::Accordion < Components::Base
  # == Initialization ==

  sig { params(multiple: T::Boolean, attributes: T.untyped).void }
  def initialize(multiple: false, **attributes)
    super(**attributes)
    @group_name = T.let(multiple ? nil : "accordion_#{SecureRandom.uuid}", T.nilable(String))
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    root_element(:div, class: "accordion", data: { slot: "accordion", controller: "accordion" }, &content)
  end

  # == Interface ==

  sig { params(attributes: T.untyped, content: T.proc.params(item: Item).void).void }
  def item(**attributes, &content)
    render Item.new(**mix({ name: @group_name }, attributes), &content)
  end
end
