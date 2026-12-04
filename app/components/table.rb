# typed: strict
# frozen_string_literal: true

class Components::Table < Components::Base
  include Slot

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    slot("table-container") do
      root_element(:table, class: "table", data: { slot: "table" }, &content)
    end
  end

  # == Interface ==

  sig { params(attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def caption(**attributes, &content)
    super(**mix({ class: "table-caption", data: { slot: "table-caption" } }, attributes), &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def header(**attributes, &content)
    slot("table-header", element: :thead, **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def body(**attributes, &content)
    slot("table-body", element: :tbody, **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def footer(**attributes, &content)
    slot("table-footer", element: :tfoot, **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.proc.void).void }
  def row(**attributes, &content)
    slot("table-row", element: :tr, **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def head(**attributes, &content)
    slot("table-head", element: :th, **attributes, &content)
  end

  sig { params(attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def cell(**attributes, &content)
    slot("table-cell", element: :td, **attributes, &content)
  end
end
