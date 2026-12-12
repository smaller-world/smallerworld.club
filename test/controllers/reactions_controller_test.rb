# typed: strict
# frozen_string_literal: true

require "test_helper"

class ReactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = T.let(users(:bob), User)
    @friend = T.let(users(:sue), User)
    @world = T.let(create_world(owner: @owner, name: "Reacting World"), World)
    @key = T.let(create_member_key(world: @world, recipient: @friend), WorldKey)
    @post = T.let(create_post(world: @world, visible_to_key_type_ids: [ @key.type_id ]), Post)
  end

  test "a member adds a reaction" do
    sign_in_as(@friend)
    assert_difference -> { @post.reactions.count }, 1 do
      post post_reactions_path(@post),
        params: {
          reaction: {
            emoji: "🔥",
          },
        }
    end
    assert_redirected_to post_reactions_path(@post)
  end

  test "a member removes their reaction" do
    reaction = @post.reactions.create!(reactor: @friend, emoji: "🔥")

    sign_in_as(@friend)
    assert_difference -> { @post.reactions.count }, -1 do
      delete reaction_path(reaction)
    end
    assert_redirected_to post_reactions_path(@post)
  end

  test "a reactor cannot remove their reaction after losing post access" do
    reaction = @post.reactions.create!(reactor: @friend, emoji: "🔥")
    reactor = open_session { |client| client.sign_in_as(@friend) }
    path = post_reactions_path(@post)
    headers = { "Turbo-Frame" => ActionView::RecordIdentifier.dom_id(@post, :reactions) }

    reactor.get(path, headers:)
    reactor.assert_response(:success)

    sign_in_as(@owner)
    delete world_key_path(@key)
    assert_redirected_to world_keys_path(@world)

    reactor.get(path, headers:)
    reactor.assert_response(:forbidden)

    reactor.delete(reaction_path(reaction))
    reactor.assert_response(:forbidden)
    assert Reaction.exists?(reaction.id)
  end

  test "a viewer cannot remove someone else's reaction" do
    reaction = @post.reactions.create!(reactor: @friend, emoji: "🔥")
    viewer = users(:jane)
    create_member_key(world: @world, recipient: viewer)
    sign_in_as(viewer)

    get post_reactions_path(@post),
      headers: { "Turbo-Frame" => ActionView::RecordIdentifier.dom_id(@post, :reactions) }
    assert_response :success

    delete reaction_path(reaction)
    assert_response :forbidden
    assert Reaction.exists?(reaction.id)
  end
end
