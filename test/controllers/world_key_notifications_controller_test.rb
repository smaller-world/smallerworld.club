# typed: true
# frozen_string_literal: true

require "test_helper"

class WorldKeyNotificationsControllerTest < ActionDispatch::IntegrationTest
  NATIVE_HEADERS = { "User-Agent" => "Hotwire Native iOS" }.freeze
  PERMISSION_TRIGGER = "[data-action~='notification-permission-bridge:retrieved@document->notification-token-bridge#requestIfNeeded:once']"

  setup do
    @world = create_world(owner: users(:bob))
    @recipient = users(:sue)
    @key = create_member_key(world: @world, recipient: @recipient)
    @visible = create_post(world: @world, visible_to_key_type_ids: [ @key.type_id ]).type!
    @hidden = @world.post_types.find_by!(name: "poem")
    @key.update!(muted_post_type_ids: [ @visible.id, @hidden.id ])
  end

  test "a recipient can enable visible subscriptions without changing hidden preferences and is prompted once" do
    sign_in_as(@recipient, device: devices(:sues_phone))
    get world_key_path(@key)
    assert_select "fieldset [role=checkbox][aria-checked=false]", count: 1
    assert_select "fieldset", text: /poem/, count: 0

    params = { world_key: { subscribed_post_type_ids: [ "", @visible.id, @hidden.id ] } }
    patch world_key_notifications_path(@key), params:, headers: NATIVE_HEADERS

    assert_redirected_to world_key_path(@key), status: :see_other
    assert_equal "your notification settings have been saved", flash[:notice]
    assert_equal [ @hidden.id ], @key.reload.muted_post_type_ids
    follow_redirect!(headers: NATIVE_HEADERS.dup)
    assert_select PERMISSION_TRIGGER, count: 1
    patch world_key_notifications_path(@key), params:, headers: NATIVE_HEADERS
    follow_redirect!(headers: NATIVE_HEADERS.dup)
    assert_select PERMISSION_TRIGGER, count: 0
  end

  test "the world owner cannot change a recipient's subscriptions" do
    sign_in_as(@world.owner!)
    assert_no_changes -> { @key.reload.muted_post_type_ids } do
      patch world_key_notifications_path(@key), params: { world_key: { subscribed_post_type_ids: [ @visible.id ] } }
    end
    assert_response :forbidden
  end
end
