# frozen_string_literal: true

class RecordKeyTypesReviewTimes < ActiveRecord::Migration[8.1]
  def up
    add_column :worlds, :key_types_review_cutoff, :timestamptz
    add_column :worlds, :key_types_reviewed_at, :timestamptz
    execute <<~SQL.squish
      UPDATE worlds SET key_types_review_cutoff = CURRENT_TIMESTAMP
      WHERE key_types_review_pending
        AND EXISTS (SELECT 1 FROM world_keys WHERE world_keys.world_id = worlds.id)
    SQL
    remove_column :worlds, :key_types_review_pending
  end

  def down
    add_column :worlds, :key_types_review_pending, :boolean, default: false, null: false
    execute <<~SQL.squish
      UPDATE worlds SET key_types_review_pending = TRUE
      WHERE key_types_review_cutoff IS NOT NULL AND key_types_reviewed_at IS NULL
    SQL
    remove_column :worlds, :key_types_reviewed_at
    remove_column :worlds, :key_types_review_cutoff
  end
end
