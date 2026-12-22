# typed: strict
# frozen_string_literal: true

class RevokeNotificationsJob < ApplicationJob
  # 100 UUIDs plus JSON framing fit in the 4096-byte APNs payload.
  BATCH_SIZE = 100

  retry_on ActionPushNative::TimeoutError,
    ActionPushNative::ConnectionError,
    ActionPushNative::ConnectionPoolTimeoutError,
    ActionPushNative::TooManyRequestsError,
    ActionPushNative::ServiceUnavailableError,
    ActionPushNative::InternalServerError,
    wait: :polynomially_longer,
    attempts: 5

  sig { params(by_recipient: T::Hash[String, T::Array[String]]).void }
  def self.enqueue_for_devices(by_recipient)
    Device.notifiable.where(owner_id: by_recipient.keys, platform: "ios").pluck(:owner_id, :id).each do |owner_id, id|
      by_recipient.fetch(owner_id).each_slice(BATCH_SIZE) do |ids|
        perform_later(owner_id, id, ids)
      end
    end
  end

  sig { params(recipient_id: String, device_id: String, ids: T::Array[String]).void }
  def perform(recipient_id, device_id, ids)
    # Retry each device independently and recheck ownership after a sign-out.
    device = Device.notifiable.find_by(id: device_id, owner_id: recipient_id, platform: "ios")
    device&.push(DevicePushNotification.silent.with_data(revoked_notification_ids: ids).new)
  end
end
