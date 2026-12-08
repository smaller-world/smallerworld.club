# typed: true
# frozen_string_literal: true

class UiDocsController < PublicController
  # == Actions ==

  # GET /ui
  def index
    render Views::UiDocs::Index
  end

  # GET /ui/:component
  def show
    component = params.fetch(:component)
    case component
    when "accordion"
      render Views::UiDocs::Accordion
    when "alert"
      render Views::UiDocs::Alert
    when "dropdown-menu"
      render Views::UiDocs::DropdownMenu
    when "toggle"
      render Views::UiDocs::Toggle
    when "toggle-group"
      render Views::UiDocs::ToggleGroup
    else
      raise ActiveRecord::RecordNotFound, "No such component"
    end
  end
end
