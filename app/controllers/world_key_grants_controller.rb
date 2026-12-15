# typed: true
# frozen_string_literal: true

class WorldKeyGrantsController < ApplicationController
  include Returnable

  # == Configuration ==

  allow_unauthenticated_access only: [ :show, :accept ]
  skip_verify_authorized only: [ :show, :accept ]
  require_world_key_types_review only: :new, world: :authorized_key_grant_world

  # == Filters ==

  rescue_from ActiveSupport::MessageVerifier::InvalidSignature, with: :render_invalid_grant

  # == Actions ==

  # GET /world_key_grants/:message
  def show
    respond_to do |format|
      format.html do
        verified_grant = verify_grant_message
        world = verified_grant.world!
        if (recipient = Current.user) && recipient.world_keys.exists?(world:)
          redirect_to(world)
        else
          render Views::WorldKeyGrants::Show.new(verified_grant:)
        end
      end
    end
  end

  # GET /worlds/:world_id/key_grants/new?key_type_id=...
  def new
    respond_to do |format|
      format.html do
        world = find_world

        grant = WorldKeyGrant.new(params.permit(:key_type_id), world:)
        grant.validate
        render Views::WorldKeyGrants::New.new(grant:, return_url:)
      end
    end
  end

  # POST /world_key_grants/:message/accept
  def accept
    respond_to do |format|
      format.turbo_stream do
        verified_grant = verify_grant_message
        if (current_user = Current.user)
          accept_key(current_user:, verified_grant:)
        else
          accept_invitation(verified_grant:)
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { params(error: ActiveSupport::MessageVerifier::InvalidSignature).void }
  def render_invalid_grant(error)
    render Views::Errors::InvalidWorldKeyGrant.new, content_type: "text/html", status: :bad_request
  end

  sig { returns(World) }
  def authorized_key_grant_world
    world = find_world
    authorize!(world, to: :manage?)
    world
  end

  sig { returns(World) }
  def find_world
    @world ||= T.let(World.friendly.find(params.fetch(:world_id)), T.nilable(World))
  end

  sig { returns(VerifiedWorldKeyGrant) }
  def verify_grant_message
    WorldKey.verify_grant(params.fetch(:message))
  end

  sig { params(current_user: User, verified_grant: VerifiedWorldKeyGrant).void }
  def accept_key(current_user:, verified_grant:)
    world = verified_grant.world!
    world_key = current_user.world_keys.build(
      world:,
      type: verified_grant.key_type,
    )
    if world_key.save
      flash[:celebrate] = true
      redirect_to(world, status: :see_other)
    else
      message = "failed to create world key"
      if (error = world_key.errors.full_messages.first)
        message = "#{message}: #{error}"
      end
      render(
        turbo_stream: turbo_stream.update(
          "flashes",
          renderable: Components::AppFlashAlert.new(message:, type: :alert),
        ),
        status: :unprocessable_content,
      )
    end
  end

  sig { params(verified_grant: VerifiedWorldKeyGrant).void }
  def accept_invitation(verified_grant:)
    world = verified_grant.world!
    invitation_params = params.expect(world_invitation: [ :recipient_phone_number ])
    recipient_phone_number = WorldInvitation.normalize_value_for(
      :recipient_phone_number,
      invitation_params.fetch(:recipient_phone_number),
    )
    invitation = world.invitations.find_or_initialize_by(recipient_phone_number:)
    if invitation.update(key_type: verified_grant.key_type)
      if hotwire_native_app?
        redirect_to(
          new_session_path(
            phone_number: recipient_phone_number,
            redirect_to: world_invitation_path(invitation),
          ),
          status: :see_other,
        )
      else
        render(turbo_stream: replace_form(verified_grant:, invitation:))
      end
    else
      render(
        turbo_stream: replace_form(verified_grant:, invitation:),
        status: :unprocessable_content,
      )
    end
  end

  sig do
    params(verified_grant: VerifiedWorldKeyGrant, invitation: WorldInvitation)
      .returns(ActiveSupport::SafeBuffer)
  end
  def replace_form(verified_grant:, invitation:)
    turbo_stream.replace(
      "accept_world_key_grant_form",
      renderable: Components::AcceptWorldKeyGrantForm.new(
        verified_grant:,
        invitation: invitation,
      ),
    )
  end
end
