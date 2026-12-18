# typed: true
# frozen_string_literal: true

require "test_helper"

module Admin
  class DashboardControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = users(:jane)
    end

    test "an admin sees the dashboard" do
      sign_in_as(@admin)
      with_admins(@admin) do
        get admin_dashboard_path
      end
      assert_response :success
      assert_select "a[href=?]", admin_reports_path
    end
  end
end
