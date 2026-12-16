# typed: true
# frozen_string_literal: true

class WorldsController < ApplicationController
  # == Configuration ==

  skip_verify_authorized only: [ :index, :new, :create ]

  # == Actions ==

  # GET /worlds
  def index
    respond_to do |format|
      format.html do
        current_user = Current.user!
        display_try_app_alert = if Rails.env.development? && (value = params[:display_try_app_alert])
          cast_boolean(value)
        end
        render Views::Worlds::Index.new(current_user:, display_try_app_alert:)
      end
    end
  end

  # GET /worlds/:id?post_type_id=...[&new_post=1][&favorited=1]
  def show
    respond_to do |format|
      format.html do
        current_user = Current.user!
        world = find_world
        authorize!(world)
        post_type_id = params[:post_type_id]
        only_post_type = if post_type_id.is_a?(String)
          authorized_scope(world.post_types).find_by(id: post_type_id)
        end
        favorited = cast_boolean(params[:favorited])
        celebrate = !!flash[:celebrate]
        request_notification_permission = !!flash[:request_notification_permission]
        new_post_dialog_open = cast_boolean(params[:new_post])
        render Views::Worlds::Show.new(
          current_user:,
          world:,
          only_post_type:,
          favorited:,
          celebrate:,
          request_notification_permission:,
          new_post_dialog_open:,
          turbo_frame_request: turbo_frame_request?,
        )
      end
    end
  end

  # GET /worlds/new
  def new
    respond_to do |format|
      format.html do
        current_user = Current.user!
        world = current_user.owned_worlds.build
        render Views::Worlds::New.new(world:)
      end
    end
  end

  # GET /worlds/:id/edit
  def edit
    respond_to do |format|
      format.html do
        world = find_world
        authorize!(world)
        render Views::Worlds::Edit.new(world:)
      end
    end
  end

  # POST /worlds
  def create
    respond_to do |format|
      format.html do
        current_user = Current.user!
        world_params = params.expect(world: [ :name, :blurb, :icon ])
        world = current_user.owned_worlds.build(**world_params)
        if world.save
          redirect_to(world, status: :see_other)
        else
          render Views::Worlds::New.new(world:), status: :unprocessable_content
        end
      end
    end
  end

  # PUT /worlds/:id
  def update
    respond_to do |format|
      format.html do
        world = find_world
        authorize!(world)
        world_params = params.expect(world: [ :name, :blurb, :icon ])
        if world.update(**world_params)
          refresh_or_redirect_to(world)
        else
          render Views::Worlds::Edit.new(world:), status: :unprocessable_content
        end
      end
    end
  end

  # DELETE /worlds/:id
  def destroy
    respond_to do |format|
      format.html do
        world = find_world
        authorize!(world)
        world.destroy
        recede_or_redirect_to(worlds_path)
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def find_world
    World.friendly.find(params.fetch(:id))
  end
end
