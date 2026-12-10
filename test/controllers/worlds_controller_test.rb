# typed: strict
# frozen_string_literal: true

require "test_helper"

class WorldsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = T.let(users(:bob), User)
    @world = T.let(create_world(owner: @owner, name: "Bob's World"), World)
  end

  test "owner creates a world" do
    sign_in_as(@owner)

    assert_difference -> { @owner.owned_worlds.count }, 1 do
      post worlds_path, params: {
        world: {
          name: "Fresh World",
          blurb: "a new place",
          icon: fixture_file_upload("world_icon.png", "image/png"),
        },
      }
    end

    world = @owner.owned_worlds.chronological.last
    assert_redirected_to world_path(world)
  end

  test "the owner's world page points to its feed and lists every post type" do
    create_post(world: @world)
    sign_in_as(@owner)

    get world_path(@world)
    assert_response :success
    assert_select "turbo-frame[src=?]", world_posts_path(@world), count: 1
    assert_select 'input[type="radio"][name="type_id"]' do |choices|
      assert_equal @world.post_types.ids.sort, choices.pluck("value").sort
    end
  end

  test "a friend's world page lists visible types and opens the selected feed" do
    friend = users(:sue)
    key = create_member_key(world: @world, recipient: friend)
    journal = create_post(world: @world, body: "shared journal", visible_to_key_type_ids: [ key.type_id ])
    poem = create_post(world: @world, type_name: "poem", body: "shared poem", visible_to_user_ids: [ friend.id ])
    create_post(world: @world, type_name: "ask", visible_to_key_type_ids: [ key.type_id ], hidden_from_user_ids: [ friend.id ])
    @world.post_types.create!(name: "reported note")
    reported_post = create_post(world: @world, type_name: "reported note", visible_to_key_type_ids: [ key.type_id ])
    reported_post.reports.create!(reporter: friend, category: "spam")

    sign_in_as(friend)
    get world_path(@world, post_type_id: journal.type_id)
    assert_response :success
    assert_select 'input[type="radio"][name="type_id"]', count: 2
    assert_select 'input[name="type_id"][value=?][checked]', journal.type_id, count: 1
    assert_select 'input[name="type_id"][value=?]', poem.type_id, count: 1
    assert_select "turbo-frame[src=?]", world_posts_path(@world, type_id: journal.type_id), count: 1

    headers = { "Turbo-Frame" => "posts" }
    get(world_posts_path(@world, type_id: journal.type_id), headers:)
    assert_response :success
    assert_includes response.body, "shared journal"
    assert_not_includes response.body, "shared poem"
  end

  test "a friend's world page opens the unfiltered feed for an unavailable type" do
    friend = users(:sue)
    key = create_member_key(world: @world, recipient: friend)
    journal = create_post(world: @world, body: "private journal")
    create_post(world: @world, type_name: "poem", body: "shared poem", visible_to_key_type_ids: [ key.type_id ])
    sign_in_as(friend)
    headers = { "Turbo-Frame" => "posts" }

    [ journal.type_id, SecureRandom.uuid ].each do |filter_id|
      get world_path(@world, post_type_id: filter_id)
      assert_response :success
      assert_select 'input[name="type_id"][value=?]', journal.type_id, count: 0
      assert_select 'input[name="type_id"][checked]', count: 0
      assert_select "turbo-frame[src=?]", world_posts_path(@world), count: 1
    end

    get(world_posts_path(@world), headers:)
    assert_response :success
    assert_includes response.body, "shared poem"
    assert_not_includes response.body, "private journal"
  end

  test "owner updates a world" do
    sign_in_as(@owner)

    patch world_path(@world),
      params: {
        world: {
          blurb: "updated blurb",
        },
      }
    assert_redirected_to world_path(@world)

    @world.reload
    assert_equal "updated blurb", @world.blurb
  end

  test "unauthenticated visitor is redirected to sign in" do
    get world_path(@world)
    assert_redirected_to new_session_path
  end
end
