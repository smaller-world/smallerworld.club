# typed: true
# frozen_string_literal: true

require "test_helper"

class AccountNotificationsControllerTest < ActionDispatch::IntegrationTest
  test "a friend can repeatedly reconcile only their own submitted revoked post IDs" do
    friend = users(:sue)
    sign_in_as(friend)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [])
    revoked = post.notifications.create!(recipient: friend, revoked_at: Time.current)
    post.notifications.create!(recipient: friend, revoked_at: Time.current)
    active = post.notifications.create!(recipient: friend)
    unrelated = key.notifications.create!(recipient: friend, revoked_at: Time.current)
    other = post.notifications.create!(recipient: users(:jane), revoked_at: Time.current)

    2.times do
      reconcile([ revoked.id, active.id, unrelated.id, other.id, SecureRandom.uuid, "legacy" ])
      assert_response :success
      assert_equal [ revoked.id ], response.parsed_body.fetch("revoked_notification_ids")
    end
  end

  test "signed-out devices cannot reconcile" do
    reconcile([ SecureRandom.uuid ])
    assert_response :unauthorized
  end

  test "more than 100 submitted identifiers are rejected" do
    sign_in_as(users(:sue))
    reconcile(Array.new(101) { SecureRandom.uuid })
    assert_response :bad_request
  end

  private

  def reconcile(ids)
    body = ids.map do |id|
      "--boundary\r\nContent-Disposition: form-data; name=\"notification_ids[]\"\r\n\r\n#{id}\r\n"
    end.join
    post account_notifications_reconcile_path,
      params: "#{body}--boundary--\r\n",
      headers: { "Content-Type" => "multipart/form-data; boundary=boundary", "Accept" => "application/json" }
  end
end
