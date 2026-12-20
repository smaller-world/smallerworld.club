# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: world_key_types
#
#  id         :uuid             not null, primary key
#  color      :string           not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  world_id   :uuid             not null
#
# Indexes
#
#  index_world_key_types_on_world_id_and_id    (world_id,id) UNIQUE
#  index_world_key_types_on_world_id_and_name  (world_id,name) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (world_id => worlds.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
class WorldKeyType < ApplicationRecord
  include NormalizesText

  # == Attributes ==

  enumerize :color, in: [ :green, :orange, :pink, :blue, :default ]

  # == Associations ==

  belongs_to :world
  has_many :world_posts, through: :world, source: :posts
  has_many :world_key_types, through: :world, source: :key_types

  has_many :keys, class_name: "WorldKey", foreign_key: :type_id, inverse_of: :type # rubocop:disable Rails/HasManyOrHasOneDependent
  has_many :invitations,
    class_name: "WorldInvitation",
    foreign_key: :key_type_id,
    inverse_of: :key_type,
    dependent: :destroy

  sig { returns(World) }
  def world!
    world or raise ActiveRecord::RecordNotFound, "Missing associated world"
  end

  # == Normalizations ==

  strips_text :name

  # == Validations ==

  validates :name,
    presence: true,
    uniqueness: { scope: :world, message: "already exists" }
  validates :color, presence: { message: "requires a selection" }

  # == Hooks ==

  before_destroy :ensure_deletable, prepend: true
  after_destroy :remove_from_posts

  # == Scopes ==

  scope :alphabetical, ->(missing_keys_last: false) {
    next order(:name) unless missing_keys_last

    order(Arel.sql(<<~SQL.squish)).order(:name)
      NOT EXISTS (
        SELECT 1 FROM world_keys
        WHERE world_keys.world_id = world_key_types.world_id
          AND world_keys.type_id = world_key_types.id
      )
    SQL
  }

  # == Default Types ==

  sig { returns(WorldKeyType) }
  def self.chosen_family_type = new(name: "chosen family", color: "pink")

  sig { returns(WorldKeyType) }
  def self.new_friends_type = new(name: "new friends", color: "green")

  sig { returns(WorldKeyType) }
  def self.acquaintances_type = new(name: "acquaintances", color: "blue")

  sig { returns(T::Array[WorldKeyType]) }
  def self.default_types
    [ chosen_family_type, new_friends_type, acquaintances_type ]
  end

  sig { returns(WorldKeyType) }
  def self.existing_friends_type = new(name: "existing friends", color: "orange")

  private

  # == Helpers ==

  sig { returns(T::Boolean) }
  def world_has_other_key_types?
    world_key_types.where.not(id:).exists?
  end

  # == Callbacks ==

  sig { void }
  def ensure_deletable
    deleting_world = destroyed_by_association&.name == :key_types
    # Serialize key type deletions within the same world.
    World.where(id: world_id).lock("FOR NO KEY UPDATE").pick(:id) unless deleting_world

    # Prevent new keys or invitations from referencing the type during deletion.
    WorldKeyType.where(id:).lock.pick(:id)

    active_keys = keys.exists?
    pending_invitations = invitations.pending_acceptance.exists?
    if active_keys
      errors.add(
        :base,
        :active_keys,
        message: "friends still have this key type",
      )
    end
    if pending_invitations
      errors.add(
        :base,
        :pending_invitations,
        message: "pending invitations still use this key type",
      )
    end
    throw :abort if active_keys || pending_invitations

    return if deleting_world || world_has_other_key_types?

    errors.add(:base, :last_key_type, message: "your world needs at least one key type")
    throw :abort
  end

  sig { void }
  def remove_from_posts
    world_posts
      .where("? = ANY(posts.visible_to_key_type_ids)", id)
      .update_all([ "visible_to_key_type_ids = array_remove(posts.visible_to_key_type_ids, ?::uuid)", id ]) # rubocop:disable Rails/SkipsModelValidations
  end
end
