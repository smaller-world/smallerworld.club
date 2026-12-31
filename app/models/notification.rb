# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: notifications
#
#  id              :uuid             not null, primary key
#  delivered_at    :timestamptz
#  noticeable_type :string           not null
#  received_at     :timestamptz
#  revoked_at      :timestamptz
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  noticeable_id   :uuid             not null
#  recipient_id    :uuid             not null
#
# Indexes
#
#  index_notifications_on_noticeable    (noticeable_type,noticeable_id)
#  index_notifications_on_recipient_id  (recipient_id)
#
# Foreign Keys
#
#  fk_rails_...  (recipient_id => users.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
class Notification < ApplicationRecord
  # == Attributes ==

  sig { returns(T.nilable(ActiveSupport::Duration)) }
  attr_accessor :delivery_delay

  sig { returns(T::Boolean) }
  def delivered? = delivered_at?

  sig { returns(T::Boolean) }
  def received? = received_at?

  sig { returns(T::Boolean) }
  def revoked? = revoked_at?

  # == Associations ==

  belongs_to :noticeable, polymorphic: true, optional: true
  belongs_to :recipient,
    class_name: "User",
    inverse_of: :received_notifications

  sig { returns(User) }
  def recipient!
    recipient or raise ActiveRecord::RecordNotFound, "Missing recipient"
  end

  sig { returns(Noticeable) }
  def noticeable!
    noticeable or
      raise ActiveRecord::RecordNotFound, "Missing associated noticeable"
  end

  # == Validations ==

  validates :noticeable, presence: true, unless: :revoked?

  # == Callbacks ==

  after_create :deliver_later, unless: [ :delivered?, :revoked? ]

  # == Scopes ==

  scope :active, -> { where(revoked_at: nil) }
  scope :revoked, -> { where.not(revoked_at: nil) }
  scope :delivered, -> { where.not(delivered_at: nil) }
  scope :undelivered, -> { where(delivered_at: nil) }

  # == Revocation ==

  sig { void }
  def revoke!
    Notification.revoke_all!(Notification.where(id:))
    reload
  end

  sig { params(notifications: T.any(PrivateRelation, PrivateAssociationRelation)).void }
  def self.revoke_all!(notifications)
    transaction do
      # Serialize with delivery and other revocations. Only the first caller sends cleanup.
      rows = notifications.active.order(:id).lock.pluck(:id, :recipient_id, :noticeable_type)
      next if rows.empty?

      now = Time.current
      where(id: rows.map(&:first)).update_all(revoked_at: now, updated_at: now) # rubocop:disable Rails/SkipsModelValidations
      ActiveRecord.after_all_transactions_commit do
        posts = rows.select { |_, _, type| type == "Post" }
        by_recipient = posts.group_by(&:second).transform_values { |group| group.map(&:first) }
        RevokeNotificationsJob.enqueue_for_devices(by_recipient)
      end
    end
  end

  # == Delivery Token ==

  generates_token_for :delivery do
    delivered? || revoked?
  end

  sig { returns(T.nilable(String)) }
  def generate_delivery_token
    generate_token_for(:delivery) unless delivered? || revoked?
  end

  sig { params(token: String).returns(T.nilable(Notification)) }
  def self.find_by_delivery_token(token)
    find_by_token_for(:delivery, token)
  end

  # == Delivery ==

  sig { void }
  def deliver
    # Hold the row until APNs handoff so cleanup cannot overtake an in-flight send.
    Notification.transaction do
      next unless Notification.where(id:).lock.pick(:id)

      reload
      push_message unless revoked? || delivered?
    end
  end

  sig { params(options: T.untyped).void }
  def deliver_later(**options)
    return if revoked? || delivered?

    DeliverNotificationJob.set(wait: delivery_delay, **options).perform_later(self)
  end

  # == Methods ==

  sig { returns(T.nilable(Message)) }
  def message
    noticeable!.notification_message(recipient: recipient!) unless revoked?
  end

  sig { void }
  def mark_as_received!
    update!(received_at: Time.current) unless revoked?
  end

  private

  # == Helpers ==

  sig { void }
  def push_message
    if (message = self.message)
      recipient = recipient!
      data = T.let({ "target_url" => message.target_url }, T::Hash[String, T.untyped])
      apple_data = T.let({ "apns-collapse-id": id }, T::Hash[Symbol, T.untyped])
      world = message.world
      if world
        apple_data.deep_merge!({
          aps: {
            "mutable-content" => 1,
          },
          icon_url: world_icon_url(world),
        })
      end
      device_notification = DevicePushNotification
        .with_data(data)
        .with_apple(apple_data)
        .new(
          thread_id: world&.id,
          title: message.title,
          body: message.body,
          badge: recipient.notifications_received_since_app_last_visited.count,
        )
      recipient.devices.notifiable.find_each do |device|
        device.push(device_notification)
      end
      update!(delivered_at: Time.current)
    else
      destroy!
    end
  end

  sig { params(world: World).returns(T.nilable(String)) }
  def world_icon_url(world)
    variant = world.notification_icon_variant
    Rails.application.routes.url_helpers
      .rails_representation_path(variant, only_path: true)
  end
end
