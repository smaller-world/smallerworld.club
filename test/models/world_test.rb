# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: worlds
#
#  id                               :uuid             not null, primary key
#  blurb                            :text
#  key_types_review_cutoff          :timestamptz
#  key_types_reviewed_at            :timestamptz
#  last_imported_v1_post_created_at :timestamptz
#  name                             :string           not null
#  created_at                       :datetime         not null
#  updated_at                       :datetime         not null
#  owner_id                         :uuid             not null
#
# Indexes
#
#  index_worlds_on_name_and_owner_id  (name,owner_id) UNIQUE
#  index_worlds_on_owner_id           (owner_id)
#
# Foreign Keys
#
#  fk_rails_...  (owner_id => users.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
require "test_helper"

class WorldTest < ActiveSupport::TestCase
  test "search supports websearch syntax and quoted values" do
    assert_equal [ worlds(:bobs_world_one) ], World.search('"First World"').to_a
    assert_equal [ worlds(:sues_world) ], World.search("Sue's").to_a
    assert_empty World.search("").to_a
  end

  test "creates an intro post on create" do
    world = create_world(owner: users(:sue), name: "Intro World")

    post = world.posts.sole
    assert_equal "welcome to my smaller world!", post.title
    assert_equal "🌎", post.emoji
    assert_equal "journal entry", post.type!.name

    starter_type_ids = world.key_types.where(name: [ "chosen family", "new friends", "acquaintances" ]).ids
    assert_equal starter_type_ids.sort, post.visible_to_key_type_ids.sort
  end

  test "persists the three starter key types for a new world" do
    world = create_world(owner: users(:sue), name: "Starter Key Types World")

    expected = {
      "chosen family" => "pink",
      "new friends" => "green",
      "acquaintances" => "blue",
    }
    assert_equal expected, world.reload.key_types.pluck(:name, :color).to_h
  end

  test "defaults its name from the owner's first name" do
    world = users(:bob).owned_worlds.build

    assert_equal "Bob's world", world.name
  end
end
