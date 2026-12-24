# typed: true
# frozen_string_literal: true

require "test_helper"

class PostNotificationRevocationTest < ActiveSupport::TestCase
  setup do
    @friend = users(:sue)
    @world = worlds(:bobs_world_two)
    @key = create_member_key(world: @world, recipient: @friend)
  end

  test "changing key type respects preserved access and revokes only newly inaccessible alerts" do
    preserved = notify_friend
    @key.update!(type: world_key_types(:bobs_chosen_family))
    assert_not preserved.reload.revoked?

    lost = notify_friend
    @key.update!(type: world_key_types(:bobs_acquaintances), preserve_historical_access: false)
    assert_predicate lost.reload, :revoked?
    assert_not preserved.reload.revoked?
  end

  test "excluding and restoring a friend leaves the delivered alert revoked without sending another" do
    notification = notify_friend
    post = notification.noticeable!
    post.update!(hidden_from_user_ids: [ @friend.id ])
    assert_predicate notification.reload, :revoked?

    post.update!(hidden_from_user_ids: [], user_ids_to_notify: [ @friend.id ])
    assert post.visible_to?(@friend)
    assert_equal [ notification.id ], post.notifications.revoked.ids
    assert_empty post.notifications.active
  end

  test "upholding a dismissed report revokes a notification issued after dismissal" do
    post = create_post(world: @world, visible_to_key_type_ids: [ @key.type_id ], user_ids_to_notify: [])
    report = post.reports.create!(reporter: @friend, category: "spam")
    report.resolve!(resolution: :dismissed, moderator: users(:jane))
    post.update!(user_ids_to_notify: [ @friend.id ])
    notification = post.notifications.find_by!(recipient: @friend)
    assert_not notification.revoked?

    report.resolve!(resolution: :upheld, moderator: users(:jane))
    assert_predicate notification.reload, :revoked?
  end

  test "deleting the post keeps the revoked UUID and invalidates delivery, token and badge" do
    post = create_post(world: @world, visible_to_key_type_ids: [ @key.type_id ], user_ids_to_notify: [ @friend.id ])
    notification = post.notifications.find_by!(recipient: @friend)
    token = notification.generate_delivery_token or raise "missing delivery token"
    assert_equal notification, Notification.find_by_delivery_token(token)
    assert_predicate @friend, :has_pending_notifications?

    post.destroy!
    notification.deliver
    assert_predicate notification.reload, :revoked?
    assert_equal [ "Post", post.id ], [ notification.noticeable_type, notification.noticeable_id ]
    assert_nil notification.message
    assert_nil notification.generate_delivery_token
    assert_nil Notification.find_by_delivery_token(token)
    assert_not @friend.has_pending_notifications?
  end

  private

  def notify_friend
    post = create_post(world: @world, visible_to_key_type_ids: [ @key.type_id ], user_ids_to_notify: [ @friend.id ])
    notification = post.notifications.find_by!(recipient: @friend)
    notification.update!(delivered_at: Time.current)
    notification
  end
end
