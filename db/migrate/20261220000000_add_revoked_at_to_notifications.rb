# frozen_string_literal: true

class AddRevokedAtToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :revoked_at, :timestamptz
  end
end
