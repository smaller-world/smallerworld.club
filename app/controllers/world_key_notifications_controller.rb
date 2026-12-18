# typed: true
# frozen_string_literal: true

class WorldKeyNotificationsController < ApplicationController
  # == Actions ==

  # PATCH /world_keys/:world_key_id/notifications
  def update
    world_key = WorldKey.find(params.fetch(:world_key_id))
    authorize!(world_key, to: :manage_notifications?)
    selected_ids = params.expect(world_key: [ subscribed_post_type_ids: [] ]).fetch(:subscribed_post_type_ids)
    visible_ids = authorized_scope(world_key.world!.post_types).ids
    previously_muted = (visible_ids - world_key.muted_post_type_ids).empty?
    world_key.assign_post_type_subscriptions(visible_ids:, selected_ids:)

    if world_key.save
      if hotwire_native_ios? && previously_muted && selected_ids.intersect?(visible_ids)
        flash[:request_notification_permission] = true
      end
      redirect_to(world_key, notice: "your notification settings have been saved", status: :see_other)
    else
      flash.now[:alert] = world_key.errors.full_messages.to_sentence
      render Views::WorldKeys::Show.new(world_key:), status: :unprocessable_content
    end
  end
end
