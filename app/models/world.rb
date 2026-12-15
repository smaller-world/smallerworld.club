# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: worlds
#
#  id                               :uuid             not null, primary key
#  blurb                            :text
#  key_types_review_cutoff          :timestamptz
#  key_types_reviewed_at            :timestamptz
#  last_imported_v1_post_created_at :timestamptz
#  name                             :string           not null
#  created_at                       :datetime         not null
#  updated_at                       :datetime         not null
#  owner_id                         :uuid             not null
#
# Indexes
#
#  index_worlds_on_name_and_owner_id  (name,owner_id) UNIQUE
#  index_worlds_on_owner_id           (owner_id)
#
# Foreign Keys
#
#  fk_rails_...  (owner_id => users.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
class World < ApplicationRecord
  extend FriendlyId
  include NormalizesText
  include PgSearch::Model

  include V1Importing

  # == Configuration ==

  NAME_MAX_LENGTH = 30
  ICON_CONTENT_TYPES = [ "image/*", "video/*" ].freeze

  # Attributes that, when changed, invalidate the on-device pass for each card.
  # Icon changes are handled separately via `after_attached :icon`.
  CARD_ATTRIBUTES = [ "name" ].freeze

  # == Attributes ==

  sig { returns(T::Boolean) }
  def key_types_review_pending?
    key_types_review_cutoff? && !key_types_reviewed_at?
  end

  # == FriendlyId ==

  friendly_id :name, use: FriendlyId::DynamicSlugged

  # == Associations ==

  belongs_to :owner, class_name: "User"
  has_many :post_types, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :cards, class_name: "Deprecated::WorldCard", dependent: :destroy

  has_many :keys, class_name: "WorldKey", dependent: :destroy
  has_many :key_recipients, -> { distinct }, through: :keys, source: :recipient

  has_many :invitations, class_name: "WorldInvitation", dependent: :destroy
  has_many :key_types, class_name: "WorldKeyType", dependent: :destroy

  accepts_nested_attributes_for :keys

  sig { returns(User) }
  def owner!
    owner or raise ActiveRecord::RecordNotFound, "Missing owner"
  end

  # == Attachments ==

  has_one_attached :icon do |attachable|
    attachable.variant(:page_icon, resize_to_fill: [ 255, 256 ])
    attachable.variant(:notification_icon, resize_to_fill: [ 192, 192 ], format: :png)
  end

  sig { returns(ActiveStorage::Attachment) }
  def icon_attachment!
    icon_attachment or raise ActiveRecord::RecordNotFound, "Missing icon attachment"
  end

  sig { returns(T.any(ActiveStorage::VariantWithRecord, ActiveStorage::Blob)) }
  def page_icon_variant
    attachment = icon_attachment!
    blob = T.must(attachment.blob)
    if blob.content_type == "image/gif"
      blob
    else
      attachment.variant(:page_icon)
    end
  end

  sig { returns(ActiveStorage::VariantWithRecord) }
  def notification_icon_variant
    attachment = icon_attachment!
    attachment.variant(:notification_icon)
  end

  # == Normalizations ==

  strips_text :name, :blurb
  nilify_blanks :blurb

  # == Validations ==

  validates :name,
    presence: true,
    length: { maximum: NAME_MAX_LENGTH },
    uniqueness: {
      scope: :owner_id,
      message: ->(_object, data) {
        value = data.fetch(:value)
        %{you have another world named "#{value}"}
      },
    }
  validates :icon,
    attached: true,
    processable_file: true,
    content_type: {
      with: %r{\A(image|video)/[a-z]+\z},
      spoofing_protection: true,
    },
    size: { less_than: 64.megabytes }

  # == Hooks ==

  after_initialize :set_default_name, if: :new_record?
  after_initialize :set_default_post_types, if: :new_record?
  after_initialize :set_default_key_types, if: :new_record?
  after_create :create_intro_post!

  # == Search ==

  pg_search_scope :search,
    against: [ :name ],
    using: {
      tsearch: {
        websearch: true,
      },
    }

  # == Scopes ==

  # scope :order_by_latest_post_visible_to, ->(user) {
  #   latest_post_at = Arel::Nodes::Grouping.new(
  #     Post.visible_to(user)
  #       .joins(:type)
  #       .where(PostType.arel_table[:world_id].eq(arel_table[:id]))
  #       .select(Post.arel_table[:created_at].maximum)
  #       .arel,
  #   )
  #   select(arel_table[Arel.star], latest_post_at.as("latest_post_at"))
  #     .order(Arel.sql("latest_post_at").desc.nulls_last)
  # }

  # == Post Types ==

  sig { returns(PostType) }
  def journal_entry_post_type!
    post_types.find_or_create_by!(name: "journal entry") do |post_type|
      post_type.icon = "huge/book-edit"
    end
  end

  # == Methods ==

  sig { params(review: WorldKeyTypesReview).returns(T::Boolean) }
  def complete_key_types_review(review)
    with_lock("FOR NO KEY UPDATE") do
      cutoff = key_types_review_cutoff
      next true unless cutoff && key_types_review_pending?
      next false unless review.valid?

      # Ignore friends who left and prevent deletion between this lookup and nested assignment.
      current_key_ids = keys.lock("FOR NO KEY UPDATE").ids.to_set
      keys_attributes = review.keys_attributes.select do |_, attributes|
        current_key_ids.include?(attributes["id"])
      end
      if review.share_past_posts_with_all_key_types
        # Preserve the current audience before reclassifying any keys.
        posts.where(created_at: ...cutoff).update_all(<<~SQL.squish) # rubocop:disable Rails/SkipsModelValidations
          visible_to_key_type_ids = ARRAY(
            SELECT id FROM world_key_types WHERE world_id = posts.world_id ORDER BY id
          ),
          visible_to_user_ids = '{}',
          hidden_from_user_ids = ARRAY(
            SELECT unnest(posts.hidden_from_user_ids)
            UNION
            SELECT world_keys.recipient_id
            FROM world_keys
            WHERE world_keys.world_id = posts.world_id
              AND NOT (
                world_keys.type_id = ANY(posts.visible_to_key_type_ids)
                OR world_keys.recipient_id = ANY(posts.visible_to_user_ids)
              )
          )
        SQL
      end
      update!(keys_attributes:, key_types_reviewed_at: Time.current)
      true
    end
  rescue ActiveRecord::RecordInvalid => invalid
    invalid.record&.errors&.each do |error|
      field = error.attribute.to_s.match?(/\Akeys(?:\.|\[|\z)/) ? :keys_attributes : :base
      review.errors.add(field, error.message)
    end
    false
  end

  private

  # == Callbacks ==

  sig { void }
  def set_default_name
    if (owner = self.owner)
      self[:name] ||= owner.default_world_name
    end
  end

  sig { void }
  def set_default_post_types
    self.post_types = PostType.default_types
  end

  sig { void }
  def set_default_key_types
    self.key_types = WorldKeyType.default_types
  end

  sig { void }
  def create_intro_post!
    posts.create!(
      type: journal_entry_post_type!,
      visible_to_key_type_ids: key_type_ids,
      created_at:,
      emoji: "🌎",
      title: "welcome to my smaller world!",
      body: <<~TEXT.squish,
        <p>hello friends! this is a special space where i'll:</p>
        <ul>
          <li value="1">keep you updated about what's <em>actually</em> going on in my life :P</li>
          <li value="2">share art and ideas and work-in-progress stuff</li>
          <li value="3">ask for help when i need it!</li>
          <li value="4">drop links to events i'm going to, so we can do more together irl</li>
          <p>thanks for joining my world :)</p>
        </ul>
      TEXT
    )
  end
end
