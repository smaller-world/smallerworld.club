# typed: true
# frozen_string_literal: true

class WorldKeysController < ApplicationController
  # == Configuration ==

  require_world_key_types_review only: [ :edit, :update ], world: :authorized_key_world

  # == Actions ==

  # GET /worlds/:world_id/keys
  def index
    respond_to do |format|
      format.html do
        current_user = Current.user!
        world = find_world
        authorize!(world, to: :manage?)
        render Views::WorldKeys::Index.new(current_user:, world:)
      end
    end
  end

  # GET /world_keys/:id
  def show
    respond_to do |format|
      format.html do
        world_key = find_world_key
        authorize!(world_key)
        render Views::WorldKeys::Show.new(
          world_key:,
          request_notification_permission: !!flash[:request_notification_permission],
        )
      end
    end
  end

  # GET /world_keys/:id/edit
  def edit
    respond_to do |format|
      format.html do
        world_key = find_world_key
        authorize!(world_key)
        render Views::WorldKeys::Edit.new(world_key:)
      end
    end
  end

  # PUT/PATCH /world_keys/:id
  def update
    respond_to do |format|
      format.html do
        world_key = find_world_key
        authorize!(world_key)
        world_key_params = params.expect(world_key: [ :type_id, :preserve_historical_access ])
        updated = world_key.with_lock do
          world_key.update(world_key_params)
        end
        if updated
          refresh_or_redirect_to([ world_key.world, :keys ], status: :see_other)
        else
          render Views::WorldKeys::Edit.new(world_key:), status: :unprocessable_content
        end
      end
    end
  end

  # DELETE /world_keys/:id
  def destroy
    respond_to do |format|
      format.html do
        world_key = find_world_key
        world = world_key.world!
        authorize!(world_key)
        world_key.destroy!
        if allowed_to?(:manage?, world)
          refresh_or_redirect_to([ world, :keys ], status: :see_other)
        else
          redirect_to(worlds_path, status: :see_other)
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def authorized_key_world
    world_key = find_world_key
    authorize!(world_key)
    world_key.world!
  end

  sig { returns(World) }
  def find_world
    World.friendly.find(params.fetch(:world_id))
  end

  sig { returns(WorldKey) }
  def find_world_key
    @world_key ||= T.let(WorldKey.find(params.fetch(:id)), T.nilable(WorldKey))
  end
end
