# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: world_keys
#
#  id                    :uuid             not null, primary key
#  muted_post_type_ids   :uuid             default([]), not null, is an Array
#  world_last_visited_at :timestamptz
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  invitation_id         :uuid
#  recipient_id          :uuid             not null
#  type_id               :uuid             not null
#  world_id              :uuid             not null
#
# Indexes
#
#  index_world_keys_on_id_and_world_id      (id,world_id) UNIQUE
#  index_world_keys_on_invitation_id        (invitation_id)
#  index_world_keys_on_muted_post_type_ids  (muted_post_type_ids) USING gin
#  index_world_keys_on_recipient_id         (recipient_id)
#  index_world_keys_on_world_id             (world_id)
#  index_world_keys_uniqueness              (world_id,recipient_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  ([invitation_id, world_id] => world_invitations[id, world_id])
#  fk_rails_...  ([world_id, type_id] => world_key_types[world_id, id])
#  fk_rails_...  (recipient_id => users.id)
#  fk_rails_...  (world_id => worlds.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
class WorldKey < ApplicationRecord
  include Noticeable

  # == Attributes ==

  attribute :preserve_historical_access, :boolean, default: true

  # == Associations ==

  belongs_to :world, inverse_of: :keys
  belongs_to :type, class_name: "WorldKeyType"
  has_many :world_invitations, through: :world, source: :invitations
  has_many :world_key_types, through: :world, source: :key_types
  has_one :world_owner, through: :world, source: :owner
  has_many :world_post_types, through: :world, source: :post_types
  has_many :world_posts, through: :world_post_types, source: :posts

  has_many :deprecated_post_type_grants, class_name: "Deprecated::PostTypeGrant", dependent: :destroy

  belongs_to :recipient, class_name: "User"
  belongs_to :invitation,
    class_name: "WorldInvitation",
    optional: true,
    dependent: :destroy

  sig { returns(World) }
  def world!
    world or raise ActiveRecord::RecordNotFound, "Missing associated world"
  end

  sig { returns(User) }
  def world_owner!
    world_owner or raise ActiveRecord::RecordNotFound, "Missing world owner"
  end

  sig { returns(User) }
  def recipient!
    recipient or raise ActiveRecord::RecordNotFound, "Missing recipient"
  end

  sig { returns(WorldKeyType) }
  def type!
    type or raise ActiveRecord::RecordNotFound, "Missing type"
  end

  # == Validations ==

  validates :type,
    inclusion: { in: :world_key_types, message: "must belong to this world" }
  validates :recipient, uniqueness: {
    scope: :world,
    message: ->(object, _data) {
      world = object.world!
      "already has a key to #{world.name}"
    },
  }
  validate :validate_recipient_not_world_owner, on: :create

  # == Hooks ==

  before_create :set_invitation, unless: :invitation_id?
  after_create_commit :create_notification_for_world_owner!
  after_create_commit :broadcast_world_keys_page_refresh
  after_update :update_visibility_on_posts, if: [ :preserve_historical_access?, :saved_change_to_type_id? ]
  after_update :revoke_inaccessible_notifications, if: :saved_change_to_type_id?
  after_destroy :revoke_inaccessible_notifications

  # == Scopes ==

  scope :with_visible_post_activity, -> {
    post_activity = Post.with_recipient_keys.unreported
      .where(world_keys: { id: reselect(:id).unscope(:order) })
      .group("world_keys.id")
      .select(<<~SQL.squish)
        world_keys.id AS world_key_id,
        MAX(posts.created_at) AS latest_post_at,
        COUNT(*) FILTER (
          WHERE world_keys.world_last_visited_at IS NULL
             OR posts.created_at > world_keys.world_last_visited_at
        ) AS unread_count
      SQL

    joins("LEFT JOIN (#{post_activity.to_sql}) post_activity ON post_activity.world_key_id = world_keys.id")
      .select("world_keys.*", "post_activity.latest_post_at", "COALESCE(post_activity.unread_count, 0) AS unread_count")
  }
  scope :with_world_and_attached_icon, -> {
    includes(world: { icon_attachment: :blob })
  }

  # == Notifications ==

  sig { override.params(recipient: User).returns(Notification::Message) }
  def notification_message(recipient:)
    world = world!
    key_recipient = recipient!
    Notification::Message.new(
      target_url: [ world, :keys ],
      title: "#{key_recipient.name} joined #{world.name}!",
      world:,
    )
  end

  # == Subscribed Post Types ==

  sig { returns(T::Array[String]) }
  def subscribed_post_type_ids
    world_post_type_ids - muted_post_type_ids
  end

  sig { params(value: T::Array[String]).void }
  def subscribed_post_type_ids=(value)
    self.muted_post_type_ids = world_post_type_ids - value
  end

  sig { params(visible_ids: T::Array[String], selected_ids: T::Array[String]).void }
  def assign_post_type_subscriptions(visible_ids:, selected_ids:)
    self.muted_post_type_ids = (muted_post_type_ids - visible_ids) | (visible_ids - selected_ids)
  end

  # == Grants ==

  sig { returns(ActiveSupport::MessageVerifier) }
  def self.grant_verifier
    Rails.application.message_verifier(:world_key_grant)
  end

  sig { params(key_type_id: String).returns(String) }
  def self.grant_message(key_type_id:)
    grant_verifier.generate({ key_type_id: })
  end

  sig { params(message: String).returns(VerifiedWorldKeyGrant) }
  def self.verify_grant(message)
    data = grant_verifier.verify(message)
    if data.is_a?(Hash) &&
        (key_type_id = data[:key_type_id]) &&
        (key_type = WorldKeyType.find_by(id: key_type_id))
      VerifiedWorldKeyGrant.new(key_type:)
    else
      raise ActiveSupport::MessageVerifier::InvalidSignature
    end
  end

  # == Methods ==

  sig { returns(T::Boolean) }
  def record_world_visit!
    update!(world_last_visited_at: Time.current)
  end

  sig { returns(Post::PrivateAssociationRelation) }
  def new_visible_world_posts_since_last_visited
    recipient = recipient!
    scope = world_posts
    if (last_visited_at = world_last_visited_at)
      scope = scope.where("posts.created_at > ?", last_visited_at)
    end
    scope.visible_to(recipient)
  end

  sig do
    params(new_type_id: String, previous_type_id: T.nilable(String))
      .returns(Post::PrivateAssociationRelation)
  end
  def posts_to_preserve_access_for(new_type_id:, previous_type_id: type_id_in_database)
    posts_eligible_for_access_preservation(previous_type_id:).where(
      "? <> ALL(posts.visible_to_key_type_ids)",
      new_type_id,
    )
  end

  sig { returns(T::Hash[String, Integer]) }
  def affected_posts_by_new_key_type_id
    posts_eligible_for_access_preservation
      .joins("CROSS JOIN world_key_types")
      .where(world_key_types: { world_id: })
      .where("world_key_types.id <> ALL(posts.visible_to_key_type_ids)")
      .group("world_key_types.id")
      .count
  end

  private

  # == Helpers ==

  sig { params(previous_type_id: T.nilable(String)).returns(Post::PrivateAssociationRelation) }
  def posts_eligible_for_access_preservation(previous_type_id: type_id_in_database)
    world_posts
      .where(
        "? = ANY(posts.visible_to_key_type_ids)",
        previous_type_id,
      )
      .where(
        "? <> ALL(posts.hidden_from_user_ids) AND ? <> ALL(posts.visible_to_user_ids)",
        recipient_id,
        recipient_id,
      )
  end

  sig { returns(T.nilable(WorldInvitation)) }
  def recipient_invitation_pending_acceptance
    recipient_phone_number = User.where(id: recipient_id).select(:phone_number)
    world_invitations.pending_acceptance
      .where(recipient_id:)
      .or(world_invitations.where(recipient_phone_number:))
      .first
  end

  # == Callbacks ==

  sig { void }
  def set_invitation
    if (invitation = recipient_invitation_pending_acceptance)
      self.invitation = invitation
    end
  end

  sig { void }
  def validate_recipient_not_world_owner
    if recipient_id == world&.owner_id
      errors.add(:recipient, "cannot be the world owner")
    end
  end

  sig { void }
  def create_notification_for_world_owner!
    notifications.create!(recipient: world_owner!)
  end

  sig { void }
  def broadcast_world_keys_page_refresh
    broadcast_refresh_to(world!, :keys)
  end

  sig { void }
  def revoke_inaccessible_notifications
    inaccessible = Post.where(world_id:).where.not(id: Post.visible_to(recipient!).select(:id))
    notifications = Notification.where(recipient_id:, noticeable_type: "Post", noticeable_id: inaccessible.select(:id))
    Notification.revoke_all!(notifications)
  end

  sig { void }
  def update_visibility_on_posts
    posts_to_preserve_access_for(new_type_id: type_id, previous_type_id: type_id_before_last_save)
      .update_all([ # rubocop:disable Rails/SkipsModelValidations
        "visible_to_user_ids = ARRAY_APPEND(posts.visible_to_user_ids, ?::uuid)",
        recipient_id,
      ])
  end
end
