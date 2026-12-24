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
    assert_queued_notification_discarded do |post, key|
      key.update!(muted_post_type_ids: [ post.type_id ])
    end
  end

  test "an individual exclusion blocks a queued notification even with a stale notification selection" do
    assert_queued_notification_discarded do |post, key|
      # Normal saves also prune the notification selection. Isolate the delivery-time audience check.
      post.update_columns(hidden_from_user_ids: [ key.recipient_id ]) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  test "another friend's pending report blocks a queued notification" do
    reporter = users(:jane)
    notification = assert_queued_notification_skipped(other_friend: reporter) do |post, _key|
      post.reports.create!(reporter:, category: "spam")
    end
    assert_predicate notification.reload, :revoked?
    assert_not notification.delivered?
  end

  test "withdrawing a queued notification keeps the post readable" do
    assert_queued_notification_discarded do |post, key|
      post.update!(user_ids_to_notify: [])
      assert post.visible_to?(key.recipient!)
    end
  end

  private

  sig { params(change: T.proc.params(post: Post, key: WorldKey).void).void }
  def assert_queued_notification_discarded(&change)
    notification = assert_queued_notification_skipped(&change)
    assert_not Notification.exists?(notification.id)
  end

  sig do
    params(other_friend: T.nilable(User), change: T.proc.params(post: Post, key: WorldKey).void).returns(Notification)
  end
  def assert_queued_notification_skipped(other_friend: nil, &change)
    friend = users(:sue)
    devices(:sues_phone).update!(push_token: "test-push-token")
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    create_member_key(world:, recipient: other_friend) if other_friend
    clear_enqueued_jobs

    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ friend.id ])
    notification = post.notifications.find_by!(recipient: friend)
    assert_enqueued_with(job: DeliverNotificationJob, args: [ notification ])
    yield(post, key)

    push_service = Minitest::Mock.new
    ActionPushNative.stub(:service_for, push_service) do
      assert_performed_jobs(1, only: DeliverNotificationJob) do
        perform_enqueued_jobs(only: DeliverNotificationJob)
      end
    end

    notification
  end
end
