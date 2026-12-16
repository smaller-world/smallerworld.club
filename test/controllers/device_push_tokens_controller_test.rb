# typed: true
# frozen_string_literal: true

require "test_helper"

class DevicePushTokensControllerTest < ActionDispatch::IntegrationTest
  test "refreshing a push token from the worlds index saves it and returns JSON" do
    device = devices(:sues_phone)
    device.update!(push_token: "previous-token")
    sign_in_as(users(:sue), device:)

    post device_push_token_path(format: :json),
      params: { _method: "patch", device: { push_token: "replacement-token" } }

    assert_response :success
    assert_equal "application/json", response.media_type
    assert_equal device.id, response.parsed_body.fetch("device_id")
    assert_equal "replacement-token", device.reload.push_token
  end

  test "enabling notifications from a world saves the push token and streams a success toast" do
    device = devices(:sues_phone)
    sign_in_as(users(:sue), device:)

    post device_push_token_path,
      params: { _method: "put", device: { push_token: "new-token" } },
      as: :turbo_stream

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_equal "new-token", device.reload.push_token
    assert_select 'turbo-stream[action="append"][target="toasts"]' do
      assert_select '[data-streamed-toast-type-value="success"]', text: "push notifications enabled <3"
    end
  end
end
