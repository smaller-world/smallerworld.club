# typed: true
# frozen_string_literal: true

require_relative "test_helpers/world_test_helper"

module NotificationFixture
  extend WorldTestHelper

  def self.create
    owner = User.find_by!(phone_number: "+14165558323")
    recipient = User.find_by!(phone_number: "+19054997382")

    owner.with_lock do
      if recipient.email_address.blank?
        recipient.update!(unconfirmed_email_address: "native-test@example.test")
        recipient.confirm_email_address!
      end

      owner.owned_worlds.where("name LIKE ?", "Notification test %").destroy_all
      tag = SecureRandom.hex(4)
      world = create_world(owner:, name: "Notification test #{tag}")
      key = create_member_key(world:, recipient:)
      audience = { visible_to_key_type_ids: [ key.type_id ] }
      body = "Moonrise #{tag}"
      post = create_post(world:, body:, **audience, user_ids_to_notify: [ recipient.id ])
      8.times { |i| create_post(world:, body: "Newer entry #{i}", **audience) }
      message = post.notification_message(recipient:) or raise "Recipient cannot receive the fixture notification"
      { recipient: recipient.id, world: world.name, target: message.target_url }
    end
  end
end
