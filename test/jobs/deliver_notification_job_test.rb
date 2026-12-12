# typed: strict
# frozen_string_literal: true

require "test_helper"

class DeliverNotificationJobTest < ActiveJob::TestCase
  test "delivers a queued post snippet only to the friend who still holds a key" do
    friend = users(:sue)
    revoked_friend = users(:bob)
    devices(:sues_phone).update!(push_token: "eligible-token")
    devices(:bobs_phone).update!(push_token: "revoked-token")
    world = create_world(owner: users(:jane))
    key = create_member_key(world:, recipient: friend)
    revoked_key = create_member_key(world:, recipient: revoked_friend)
    clear_enqueued_jobs

    body = "a post for friends"
    post = create_post(
      world:,
      body:,
      visible_to_key_type_ids: [ key.type_id ],
      user_ids_to_notify: [ friend.id, revoked_friend.id ],
    )
    [ friend, revoked_friend ].each do |recipient|
      notification = post.notifications.find_by!(recipient:)
      assert_enqueued_with(job: DeliverNotificationJob, args: [ notification ])
    end
    revoked_key.destroy!

    push_service = Minitest::Mock.new
    push_service.expect(:push, nil) do |notification|
      notification.token == "eligible-token" && notification.body == body
    end
    ActionPushNative.stub(:service_for, push_service) do
      assert_performed_jobs 2, only: DeliverNotificationJob do
        perform_enqueued_jobs(only: DeliverNotificationJob)
      end
    end
    push_service.verify
  end

  test "deletes a queued post notification when the recipient mutes its post type" do
    friend = users(:sue)
    devices(:sues_phone).update!(push_token: "test-push-token")
    world = create_world(owner: users(:bob))
    key = create_member_key(world:, recipient: friend)
    clear_enqueued_jobs

    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ friend.id ])
    notification = post.notifications.find_by!(recipient: friend)
    assert_enqueued_with(job: DeliverNotificationJob, args: [ notification ])
    key.update!(muted_post_type_ids: [ post.type_id ])

    push_service = Minitest::Mock.new
    ActionPushNative.stub(:service_for, push_service) do
      assert_performed_jobs 1, only: DeliverNotificationJob do
        perform_enqueued_jobs(only: DeliverNotificationJob)
      end
    end

    assert_not Notification.exists?(notification.id)
  end
end
