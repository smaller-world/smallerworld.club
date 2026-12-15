# typed: true
# frozen_string_literal: true

class UiDocsController < PublicController
  # == Actions ==

  # GET /ui
  def index
    respond_to do |format|
      format.html do
        render Views::UiDocs::Index
      end
    end
  end

  # GET /ui/:component
  def show
    respond_to do |format|
      format.html do
        component = params.fetch(:component)
        case component
        when "accordion"
          render Views::UiDocs::Accordion
        when "alert"
          render Views::UiDocs::Alert
        when "dropdown-menu"
          render Views::UiDocs::DropdownMenu
        when "select"
          render Views::UiDocs::Select
        when "toggle"
          render Views::UiDocs::Toggle
        when "toggle-group"
          render Views::UiDocs::ToggleGroup
        else
          raise ActiveRecord::RecordNotFound, "No such component"
        end
      end
    end
  end
end
