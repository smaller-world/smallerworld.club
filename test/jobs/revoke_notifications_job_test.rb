# typed: true
# frozen_string_literal: true

require "test_helper"

class RevokeNotificationsJobTest < ActiveJob::TestCase
  setup do
    @friend = users(:sue)
    @world = worlds(:bobs_world_two)
    @key = create_member_key(world: @world, recipient: @friend)
    devices(:sues_phone).update!(push_token: "phone")
  end

  test "revoking a key sends one targeted cleanup per device even after repeated revocation" do
    devices(:sues_tablet).update!(push_token: "tablet")
    other_world = worlds(:bobs_world_one)
    other_key = create_member_key(world: other_world, recipient: @friend)
    unrelated = delivered_alert(other_world, other_key)
    alerts = Array.new(2) { delivered_alert(@world, @key) }

    requests = capture_pushes do
      @key.destroy!
      alerts.first.revoke!
    end
    assert_not unrelated.reload.revoked?
    assert_equal [ "3/device/phone", "3/device/tablet" ], requests.map(&:first).sort
    requests.each do |_, payload, _|
      assert_equal alerts.map(&:id).sort, payload.fetch(:revoked_notification_ids).sort
    end
  end

  test "large cleanups send all IDs in separate silent APNs payloads under 4096 bytes" do
    ids = Array.new(101) { SecureRandom.uuid }
    requests = capture_pushes do
      RevokeNotificationsJob.enqueue_for_devices(@friend.id => ids)
    end
    assert_equal 2, requests.length
    sent = requests.flat_map do |_, payload, headers|
      assert_operator(payload.to_json.bytesize, :<=, 4096)
      assert_equal({ "content-available": 1 }, payload.fetch(:aps))
      assert_equal "background", headers.fetch(:"apns-push-type")
      assert_equal 5, headers.fetch(:"apns-priority")
      assert_not headers.key?(:"apns-collapse-id")
      payload.fetch(:revoked_notification_ids)
    end
    assert_equal ids.sort, sent.sort
  end

  private

  def delivered_alert(world, key)
    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ @friend.id ])
    alert = post.notifications.find_by!(recipient: @friend)
    alert.update!(delivered_at: Time.current)
    alert
  end

  def capture_pushes(&block)
    requests = []
    http = Object.new
    http.define_singleton_method(:post) do |path, json:, headers:|
      requests << [ path, json, headers ]
      Struct.new(:error).new(nil)
    end
    service = ActionPushNative::Service::Apns.new(topic: "test")
    service.stub(:httpx_session, http) do
      ActionPushNative.stub(:service_for, service) do
        perform_enqueued_jobs(only: RevokeNotificationsJob, &block)
      end
    end
    requests
  end
end
