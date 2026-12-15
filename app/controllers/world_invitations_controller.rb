# typed: true
# frozen_string_literal: true

class WorldInvitationsController < ApplicationController
  include Returnable

  # == Configuration ==

  require_world_key_types_review only: [ :new, :create ], world: :authorized_inviting_world
  require_world_key_types_review only: [ :edit, :update ], world: :authorized_invitation_world

  # == Actions ==

  # GET /invitations/:id
  def show
    respond_to do |format|
      format.html do
        invitation = WorldInvitation.pending_acceptance.find(params.fetch(:id))
        authorize!(invitation)
        grant_message = WorldKey.grant_message(key_type_id: invitation.key_type_id)
        redirect_to(world_key_grant_path(grant_message:))
      end
    end
  end

  # GET /worlds/:world_id/invitations/new?recipient_id=...[&return_to=...]
  def new
    respond_to do |format|
      format.html do
        world = find_world
        recipient_id = params.fetch(:recipient_id)
        recipient = User.find(recipient_id)
        invitation = world.invitations.build(recipient:)
        render Views::WorldInvitations::New.new(invitation:, return_url:)
      end
    end
  end

  # GET /invitations/:id/edit
  def edit
    respond_to do |format|
      format.html do
        invitation = find_invitation
        render Views::WorldInvitations::Edit.new(invitation:)
      end
    end
  end

  # POST /worlds/:world_id/invitations
  def create
    respond_to do |format|
      format.html do
        world = find_world
        invitation_params = params.expect(world_invitation: [ :recipient_id, :key_type_id ])
        invitation = world.invitations.build(**invitation_params)
        return_url = self.return_url
        if invitation.save
          if return_url
            recipient = invitation.recipient!
            redirect_to(
              return_url,
              status: :see_other,
              notice: "invitation sent to #{recipient.name}!",
            )
          else
            refresh_or_redirect_to([ world, :keys ], status: :see_other)
          end
        else
          render(
            Views::WorldInvitations::New.new(invitation:, return_url:),
            status: :unprocessable_content,
          )
        end
      end
    end
  end

  # PUT/PATCH /worlds/:world_id/invitations
  def update
    respond_to do |format|
      format.html do
        invitation = find_invitation
        invitation_params = params.expect(world_invitation: [ :key_type_id ])
        if invitation.update(**invitation_params)
          refresh_or_redirect_to([ invitation.world, :keys ], status: :see_other)
        else
          render(
            Views::WorldInvitations::Edit.new(invitation:),
            status: :unprocessable_content,
          )
        end
      end
    end
  end

  # DELETE /worlds/:world_id/invitations
  def destroy
    respond_to do |format|
      format.html do
        invitation = find_invitation
        authorize!(invitation)
        world = invitation.world!
        invitation.destroy!
        refresh_or_redirect_to([ world, :keys ], status: :see_other)
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def authorized_inviting_world
    world = find_world
    authorize!(world, to: :manage?)
    world
  end

  sig { returns(World) }
  def authorized_invitation_world
    invitation = find_invitation
    authorize!(invitation)
    invitation.world!
  end

  sig { returns(WorldInvitation) }
  def find_invitation
    @invitation ||= T.let(WorldInvitation.find(params.fetch(:id)), T.nilable(WorldInvitation))
  end

  sig { returns(World) }
  def find_world
    @world ||= T.let(World.friendly.find(params.fetch(:world_id)), T.nilable(World))
  end
end
