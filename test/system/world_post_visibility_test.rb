# typed: strict
# frozen_string_literal: true

require "application_system_test_case"

class WorldPostVisibilityTest < ApplicationSystemTestCase
  test "an open feed removes a post when the friend loses access" do
    world = create_world(owner: users(:bob))
    friend = users(:sue)
    key = create_member_key(world:, recipient: friend)
    post = create_post(
      world:,
      body: "post that becomes private",
      visible_to_key_type_ids: [ key.type_id ],
    )
    create_post(
      world:,
      body: "post that stays shared",
      visible_to_key_type_ids: [ key.type_id ],
    )
    item_id = ActionView::RecordIdentifier.dom_id(post, :item)

    sign_in_as(friend)
    visit world_path(world)
    assert_selector("li", id: item_id, text: "post that becomes private")
    assert_turbo_cable_stream_source(post, connected: true)

    post.update!(visible_to_key_type_ids: [])

    assert_no_selector("li", id: item_id, visible: :all, wait: 10)
    assert_text "post that stays shared"
  end
end
