# typed: strict
# frozen_string_literal: true

require "test_helper"

class WorldKeyTypesReviewsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = T.let(users(:bob), User)
    @world = T.let(create_world(owner: @owner, name: "Review World"), World)
    @world.update!(key_types_review_cutoff: 1.day.ago)
  end

  test "the review returns until saved and only the owner can submit it" do
    friend = users(:sue)
    create_member_key(world: @world, recipient: friend)
    create_post(world: @world, body: "already shared", visible_to_user_ids: [ friend.id ])

    sign_in_as(@owner)
    get world_path(@world)
    assert_select "form[action=?]", world_key_types_review_path(@world)
    get worlds_path
    get world_path(@world)
    assert_select "form[action=?]", world_key_types_review_path(@world)

    sign_in_as(friend)
    get world_path(@world)
    assert_select "form[action=?]", world_key_types_review_path(@world), count: 0
    get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
    assert_includes response.body, "already shared"
    submit_review(share: "1")
    assert_response :forbidden
    assert_predicate @world.reload, :key_types_review_pending?
  end

  test "changing a friend's type preserves access with the switch off" do
    friend = users(:sue)
    key = create_member_key(world: @world, recipient: friend)
    chosen_family = @world.key_types.find_by!(name: "chosen family")
    create_post(world: @world, body: "shared while review was pending", visible_to_key_type_ids: [ key.type_id ])

    sign_in_as(@owner)
    get world_path(@world)
    assert_select 'el-select[name="world_key_types_review[keys_attributes][0][type_id]"] el-option[value=?]', chosen_family.id
    assert_select 'input[type="checkbox"][name="world_key_types_review[share_past_posts_with_all_key_types]"][checked]', count: 0
    preservation_input = css_select('input[name="world_key_types_review[keys_attributes][0][preserve_historical_access]"]').first
    assert preservation_input
    submit_review(share: "0", keys: {
      "0" => { id: key.id, type_id: chosen_family.id, preserve_historical_access: preservation_input["value"] },
    })
    assert_redirected_to world_path(@world)
    follow_redirect!
    assert_select "form[action=?]", world_key_types_review_path(@world), count: 0
    assert_equal chosen_family.id, key.reload.type_id

    sign_in_as(friend)
    get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
    assert_includes response.body, "shared while review was pending"
  end

  test "sharing preserves current access, applies only to historical posts, and ignores a replay" do
    included_friend = users(:sue)
    excluded_friend = users(:jane)
    outside_friend = User.create!(
      name: "Gary",
      email_address: "gary@example.com",
      phone_number: "+14165550124",
      time_zone_name: "America/Toronto",
    )
    future_friend = User.create!(
      name: "Cara",
      email_address: "cara@example.com",
      phone_number: "+14165550125",
      time_zone_name: "America/Toronto",
    )
    create_member_key(world: @world, recipient: included_friend)
    create_member_key(world: @world, recipient: excluded_friend)
    create_member_key(world: @world, recipient: outside_friend)
    historical = create_post(
      world: @world,
      body: "historical journal",
      created_at: 2.days.ago,
      visible_to_user_ids: [ included_friend.id, excluded_friend.id ],
      hidden_from_user_ids: [ excluded_friend.id ],
    )
    create_post(world: @world, body: "new private journal")

    sign_in_as(included_friend)
    get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
    assert_includes response.body, "historical journal"

    [ outside_friend, excluded_friend ].each do |friend|
      sign_in_as(friend)
      get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
      assert_response :success
      assert_not_includes response.body, "historical journal"
    end

    sign_in_as(@owner)
    get world_path(@world)
    new_type = @world.key_types.create!(name: "neighbors", color: :orange)
    submit_review(share: "1")
    assert_redirected_to world_path(@world)
    @world.keys.create!(recipient: future_friend, type: new_type)

    [ outside_friend, excluded_friend ].each do |friend|
      sign_in_as(friend)
      get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
      assert_response :success
      assert_not_includes response.body, "historical journal"
    end

    [ included_friend, future_friend ].each do |friend|
      sign_in_as(friend)
      get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
      assert_includes response.body, "historical journal"
      assert_not_includes response.body, "new private journal"
    end
    assert_empty historical.reload.visible_to_user_ids

    historical.update!(visible_to_key_type_ids: [])
    sign_in_as(@owner)
    submit_review(share: "1")
    assert_redirected_to world_path(@world)
    assert_empty historical.reload.visible_to_key_type_ids
  end

  test "a deleted key type leaves the review pending and reports an error above the list" do
    first_key = create_member_key(world: @world, recipient: users(:sue))
    second_key = create_member_key(world: @world, recipient: users(:jane))
    original_type_id = first_key.type_id
    chosen_family = @world.key_types.find_by!(name: "chosen family")
    stale_type = @world.key_types.find_by!(name: "acquaintances")

    sign_in_as(@owner)
    get world_path(@world)
    stale_type.destroy!
    submit_review(share: "0", keys: {
      "0" => { id: first_key.id, type_id: chosen_family.id, preserve_historical_access: "1" },
      "1" => { id: second_key.id, type_id: stale_type.id, preserve_historical_access: "1" },
    })

    assert_response :unprocessable_content
    assert_select 'turbo-stream[action="replace"][target="world_key_types_review_form"]' do
      assert_select "template form#world_key_types_review_form fieldset", text: /must belong to this world/
    end
    assert_predicate @world.reload, :key_types_review_pending?
    assert_equal original_type_id, first_key.reload.type_id
    assert_equal original_type_id, second_key.reload.type_id

    submit_review(share: "0", keys: {
      "0" => { id: first_key.id, type_id: chosen_family.id, preserve_historical_access: "1" },
      "1" => { id: second_key.id, type_id: original_type_id, preserve_historical_access: "1" },
    })
    assert_redirected_to world_path(@world)
    assert_not_predicate @world.reload, :key_types_review_pending?
    assert_equal chosen_family.id, first_key.reload.type_id
    assert_equal original_type_id, second_key.reload.type_id
  end

  private

  sig { params(share: String, keys: T::Hash[String, T.untyped]).void }
  def submit_review(share:, keys: {})
    patch(
      world_key_types_review_path(@world),
      params: {
        world_key_types_review: { share_past_posts_with_all_key_types: share, keys_attributes: keys },
      },
      as: :turbo_stream,
    )
  end
end
