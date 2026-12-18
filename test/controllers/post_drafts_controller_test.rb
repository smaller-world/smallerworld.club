# typed: strict
# frozen_string_literal: true

require "test_helper"

class PostDraftsControllerTest < ActionDispatch::IntegrationTest
  test "restoring a draft waits for the world's key types review" do
    owner = users(:bob)
    world = worlds(:bobs_world_two)
    create_member_key(world:, recipient: users(:sue))
    world.update!(key_types_review_cutoff: 1.day.ago)
    post_type = post_types(:bobs_second_journal_entry)
    sign_in_as(owner)

    post restore_world_post_draft_path(world),
      params: {
        post: { type_id: post_type.id, body: "a saved draft" },
      },
      as: :turbo_stream

    assert_redirected_to world_path(world), status: :see_other
    assert_empty flash.to_hash
  end
end
