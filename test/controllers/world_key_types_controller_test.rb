# typed: strict
# frozen_string_literal: true

require "test_helper"

class WorldKeyTypesControllerTest < ActionDispatch::IntegrationTest
  test "an owner cannot delete the last key type even when it is unused" do
    world = worlds(:bobs_world_one)
    key_type = world.key_types.create!(name: "new friends", color: "green")
    sign_in_as(world.owner!)

    delete world_key_type_path(key_type)

    assert_response :unprocessable_content
    assert_includes response.body, "your world needs at least one key type"
    assert world.key_types.exists?(key_type.id)
  end
end
