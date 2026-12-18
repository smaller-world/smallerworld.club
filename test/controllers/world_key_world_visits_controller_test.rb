# typed: strict
# frozen_string_literal: true

require "test_helper"

class WorldKeyWorldVisitsControllerTest < ActionDispatch::IntegrationTest
  test "a world owner cannot clear a friend's unread count by recording a visit for them" do
    owner = users(:bob)
    friend = users(:sue)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    create_post(world:, visible_to_key_type_ids: [ key.type_id ])

    sign_in_as(friend)
    get worlds_path
    assert_select "a[href=?] span", world_path(world), text: "1"

    open_session do |client|
      client.sign_in_as(owner)
      client.post world_key_world_visits_path(key), as: :json
      client.assert_response(:forbidden)
    end

    get worlds_path
    assert_select "a[href=?] span", world_path(world), text: "1"
  end
end
