# typed: true
# frozen_string_literal: true

class WorldKeyGrantsController < ApplicationController
  include Returnable

  # == Configuration ==

  allow_unauthenticated_access only: [ :show, :accept, :save ]
  skip_verify_authorized only: [ :show, :accept, :save ]
  require_world_key_types_review only: :new, world: :authorized_key_grant_world

  # == Filters ==

  rescue_from ActiveSupport::MessageVerifier::InvalidSignature, with: :render_invalid_grant

  # == Actions ==

  # GET /world_key_grants/:grant_message
  def show
    respond_to do |format|
      format.html do
        verified_grant = verify_grant_message
        world = verified_grant.world!
        if (recipient = Current.user)
          return redirect_to(world) if recipient.world_keys.exists?(world:)

          world_key = recipient.world_keys.build(world:, type: verified_grant.key_type)
          form = Components::AcceptWorldKeyGrantForm.new(
            verified_grant:,
            world_key:,
          )
        elsif hotwire_native_app?
          return request_authentication
        else
          form = Components::SaveWorldKeyGrantForm.new(
            verified_grant:,
            invitation: verified_grant.build_invitation,
          )
        end
        render Views::WorldKeyGrants::Show.new(world:, form:)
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

  # POST /world_key_grants/:grant_message/accept
  def accept
    respond_to do |format|
      format.turbo_stream do
        verified_grant = verify_grant_message
        if (current_user = Current.user)
          create_key(current_user:, verified_grant:)
        else
          redirect_to(world_key_grant_path(grant_message:), status: :see_other)
        end
      end
    end
  end

  # POST /world_key_grants/:grant_message/save
  def save
    respond_to do |format|
      format.turbo_stream do
        verified_grant = verify_grant_message
        if authenticated? || hotwire_native_app?
          redirect_to(world_key_grant_path(grant_message:), status: :see_other)
        else
          save_invitation(verified_grant:)
        end
      end
    end
  end

  private

  # == Helpers ==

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

  sig { returns(String) }
  def grant_message
    request.path_parameters.fetch(:grant_message)
  end

  sig { returns(VerifiedWorldKeyGrant) }
  def verify_grant_message
    WorldKey.verify_grant(grant_message)
  end

  sig { params(error: ActiveSupport::MessageVerifier::InvalidSignature).void }
  def render_invalid_grant(error)
    render Views::Errors::InvalidWorldKeyGrant, content_type: "text/html", status: :bad_request
  end

  sig { params(current_user: User, verified_grant: VerifiedWorldKeyGrant).void }
  def create_key(current_user:, verified_grant:)
    world = verified_grant.world!
    world_key = current_user.world_keys.build(
      world:,
      type: verified_grant.key_type,
    )
    selected_ids = params.expect(world_key: [ subscribed_post_type_ids: [] ]).fetch(:subscribed_post_type_ids)
    visible_ids = verified_grant.visible_post_types_for(current_user).ids
    world_key.assign_post_type_subscriptions(visible_ids:, selected_ids:)
    if world_key.save
      flash[:celebrate] = true
      if hotwire_native_ios? && selected_ids.intersect?(visible_ids)
        flash[:request_notification_permission] = true
      end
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
  def save_invitation(verified_grant:)
    world = verified_grant.world!
    invitation_params = params.expect(world_invitation: [ :recipient_phone_number ])
    recipient_phone_number = WorldInvitation.normalize_value_for(
      :recipient_phone_number,
      invitation_params.fetch(:recipient_phone_number),
    )
    invitation = world.invitations.find_or_initialize_by(recipient_phone_number:)
    saved = invitation.update(key_type: verified_grant.key_type)
    render(
      turbo_stream: turbo_stream.replace(
        "save_world_key_grant_form",
        renderable: Components::SaveWorldKeyGrantForm.new(
          verified_grant:,
          invitation:,
          saved:,
        ),
      ),
      status: saved ? :ok : :unprocessable_content,
    )
  end
end
