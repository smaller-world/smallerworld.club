# typed: true
# frozen_string_literal: true

class AddUserIdsToNotifyToPosts < ActiveRecord::Migration[8.1]
  def change
    rename_column :posts, :quiet, :notify_by_default
    change_column_default :posts, :notify_by_default, from: false, to: true
    add_column :posts, :user_ids_to_notify, :uuid, array: true, default: [], null: false
    up_only do
      execute <<~SQL.squish
        UPDATE posts SET notify_by_default = NOT notify_by_default;
        UPDATE posts SET user_ids_to_notify = ARRAY(
          SELECT world_keys.recipient_id FROM world_keys
          WHERE world_keys.world_id = posts.world_id
            AND (world_keys.type_id = ANY(posts.visible_to_key_type_ids)
                 OR world_keys.recipient_id = ANY(posts.visible_to_user_ids))
            AND NOT (world_keys.recipient_id = ANY(posts.hidden_from_user_ids))
            AND NOT (posts.type_id = ANY(world_keys.muted_post_type_ids))
          ORDER BY world_keys.recipient_id
        )
        WHERE posts.notify_by_default;
      SQL
    end

    reversible do |direction|
      direction.down { execute "UPDATE posts SET notify_by_default = NOT notify_by_default" }
    end
  end
end
