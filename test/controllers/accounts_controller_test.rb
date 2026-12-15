# typed: true
# frozen_string_literal: true

require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  test "deleting an account removes its saved post exceptions and preserves other users' exceptions" do
    user = users(:sue)
    other_friend = users(:jane)
    owner = users(:bob)
    current_world = create_world(owner:, name: "current world")
    former_world = create_world(owner:, name: "former world")
    posts = [ current_world, former_world ].map do |world|
      membership = create_member_key(world:, recipient: user)
      other_membership = create_member_key(world:, recipient: other_friend)
      ids = [ user.id, other_friend.id ]
      post = create_post(world:, visible_to_user_ids: ids, hidden_from_user_ids: ids)
      other_membership.destroy!
      membership.destroy! if world == former_world
      post
    end
    sign_in_as(user)

    delete account_path

    assert_redirected_to root_path
    assert_not User.exists?(user.id)
    posts.each do |post|
      assert_equal [ other_friend.id ], post.reload.visible_to_user_ids
      assert_equal [ other_friend.id ], post.hidden_from_user_ids
    end
  end
end
