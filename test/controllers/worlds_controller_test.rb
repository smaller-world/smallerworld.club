# typed: strict
# frozen_string_literal: true

require "test_helper"

class WorldsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = T.let(users(:bob), User)
    @world = T.let(create_world(owner: @owner, name: "Bob's World"), World)
  end

  test "unauthenticated visitor to the worlds index is redirected to sign in" do
    get worlds_path
    assert_redirected_to new_session_path
  end

  test "counts only visible posts newer than the friend's last world visit" do
    friend = users(:sue)
    world = travel_to(3.hours.ago) { create_world(owner: users(:bob)) }
    key = create_member_key(world:, recipient: friend)
    key.update!(world_last_visited_at: 1.hour.ago)
    key_type_ids = [ key.type_id ]

    create_post(world:, visible_to_key_type_ids: key_type_ids, created_at: 2.hours.ago)
    create_post(world:, visible_to_key_type_ids: key_type_ids)
    create_post(world:, visible_to_user_ids: [ friend.id ])
    create_post(world:, visible_to_key_type_ids: key_type_ids, hidden_from_user_ids: [ friend.id ])
    reported_post = create_post(world:, visible_to_key_type_ids: key_type_ids)
    reported_post.reports.create!(reporter: friend, category: "spam")

    sign_in_as(friend)
    get worlds_path

    assert_response :success
    assert_select "a[href=?] span", world_path(world), text: "2"
  end

  test "orders a friend's worlds by the latest post they can see after moderation" do
    friend = users(:sue)
    owner = users(:bob)
    older_world, newer_world = travel_to(4.hours.ago) do
      [ create_world(owner:, name: "Older World"), create_world(owner:, name: "Newer World") ]
    end
    older_key = create_member_key(world: older_world, recipient: friend)
    newer_key = create_member_key(world: newer_world, recipient: friend)
    create_post(world: older_world, created_at: 3.hours.ago, visible_to_key_type_ids: [ older_key.type_id ])
    create_post(world: newer_world, created_at: 2.hours.ago, visible_to_key_type_ids: [ newer_key.type_id ])
    newest_post = create_post(world: older_world, created_at: 1.hour.ago, visible_to_key_type_ids: [ older_key.type_id ])
    report = newest_post.reports.create!(reporter: friend, category: "spam")
    moderator = users(:jane)
    sign_in_as(friend)

    world_paths = [ world_path(older_world), world_path(newer_world) ]
    [ nil, "upheld", "dismissed" ].each do |resolution|
      report.resolve!(resolution:, moderator:) if resolution
      get worlds_path

      assert_response :success
      links = css_select("a[href]").map { |link| link["href"] } & world_paths
      expected = resolution == "dismissed" ? world_paths : world_paths.reverse
      assert_equal expected, links, "world order with a #{resolution || 'pending'} report"
    end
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
    private_post = create_post(world: @world, type_name: "ask", body: "private ask")
    create_post(world: @world, type_name: "poem", body: "shared poem", visible_to_key_type_ids: [ key.type_id ])
    sign_in_as(friend)
    headers = { "Turbo-Frame" => "posts" }

    [ private_post.type_id, SecureRandom.uuid ].each do |filter_id|
      get world_path(@world, post_type_id: filter_id)
      assert_response :success
      assert_select 'input[name="type_id"][value=?]', private_post.type_id, count: 0
      assert_select 'input[name="type_id"][checked]', count: 0
      assert_select "turbo-frame[src=?]", world_posts_path(@world), count: 1
    end

    get(world_posts_path(@world), headers:)
    assert_response :success
    assert_includes response.body, "shared poem"
    assert_not_includes response.body, "private ask"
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
