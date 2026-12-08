# typed: true
# frozen_string_literal: true

require "test_helper"

class PostNotificationDefaultsTest < ActiveSupport::TestCase
  test "notification defaults and legacy recipients migrate and quiet values roll back" do
    db = ActiveRecord::Base.connection
    unless db.pool.db_config.host == "127.0.0.1" &&
        db.current_database.start_with?("smallerworld_cutover_rehearsal_")
      skip "requires a disposable cutover rehearsal database on 127.0.0.1"
    end

    world = create_world(owner: users(:bob))
    friend = users(:sue)
    key = create_member_key(world:, recipient: friend)
    muted_key = create_member_key(world:, recipient: users(:jane))
    type = world.post_types.find_by!(name: "journal entry")
    muted_key.update!(muted_post_type_ids: [ type.id ])

    migrations = db.pool.migration_context
    version = 20261129000000
    migrations.run(:down, version)

    notifying_id = insert_legacy_post(db, world, type, key.type_id)
    quiet_id = insert_legacy_post(db, world, type, key.type_id, quiet: true)

    migrations.run(:up, version)
    columns = db.columns(:posts).index_by(&:name)
    assert_equal "true", columns.fetch("notify_by_default").default
    assert_equal "{}", columns.fetch("user_ids_to_notify").default
    assert_equal [ true, friend.id ], db.select_rows(<<~SQL.squish).sole
      SELECT notify_by_default, array_to_string(user_ids_to_notify, ',')
      FROM posts WHERE id = #{db.quote(notifying_id)}
    SQL
    assert_equal [ false, 0 ], db.select_rows(<<~SQL.squish).sole
      SELECT notify_by_default, cardinality(user_ids_to_notify)
      FROM posts WHERE id = #{db.quote(quiet_id)}
    SQL

    migrations.run(:down, version)
    assert_equal "false", db.columns(:posts).index_by(&:name).fetch("quiet").default
    assert_equal({ notifying_id => false, quiet_id => true }, db.select_rows(<<~SQL.squish).to_h)
      SELECT id, quiet FROM posts WHERE id IN (#{db.quote(notifying_id)}, #{db.quote(quiet_id)})
    SQL
  end

  private

  def insert_legacy_post(db, world, type, key_type_id, quiet: false)
    db.select_value(<<~SQL.squish)
      INSERT INTO posts (world_id, type_id, visible_to_key_type_ids, plain_body, created_at, updated_at, quiet)
      VALUES (
        #{db.quote(world.id)}, #{db.quote(type.id)}, ARRAY[#{db.quote(key_type_id)}]::uuid[],
        'legacy post', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, #{db.quote(quiet)}
      )
      RETURNING id
    SQL
  end
end
