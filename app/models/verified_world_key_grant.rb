# typed: strict
# frozen_string_literal: true

class VerifiedWorldKeyGrant
  extend T::Sig
  include SmartProperties

  # == Properties ==

  property! :key_type, accepts: WorldKeyType

  # == Methods ==

  sig { returns(World) }
  def world!
    key_type.world!
  end

  sig { params(recipient: User).returns(PostType::PrivateAssociationRelation) }
  def visible_post_types_for(recipient)
    world = world!
    posts = world.posts.unreported.shared_with(key_type_id: key_type.id, recipient_id: recipient.id)
    world.post_types.where(id: posts.select(:type_id))
  end

  sig { params(attributes: T.untyped).returns(WorldInvitation) }
  def build_invitation(**attributes)
    world!.invitations.build(**attributes)
  end

  sig { returns(String) }
  def grant_message
    WorldKey.grant_message(key_type_id: key_type.id)
  end
end
