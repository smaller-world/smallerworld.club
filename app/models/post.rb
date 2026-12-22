# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: posts
#
#  id                            :uuid             not null, primary key
#  emoji                         :string
#  favorited_at                  :timestamptz
#  hidden_from_user_ids          :uuid             default([]), not null, is an Array
#  notify_by_default             :boolean          default(TRUE), not null
#  ordered_images_attachment_ids :uuid             default([]), not null, is an Array
#  plain_body                    :text             not null
#  title                         :string
#  user_ids_to_notify            :uuid             default([]), not null, is an Array
#  v1_attributes                 :jsonb
#  visible_to_key_type_ids       :uuid             default([]), not null, is an Array
#  visible_to_user_ids           :uuid             default([]), not null, is an Array
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  type_id                       :uuid             not null
#  world_id                      :uuid             not null
#
# Indexes
#
#  index_posts_on_favorited_at            (favorited_at)
#  index_posts_on_hidden_from_user_ids    (hidden_from_user_ids) USING gin
#  index_posts_on_notify_by_default       (notify_by_default)
#  index_posts_on_type_id_and_created_at  (type_id,created_at)
#  index_posts_on_world_id                (world_id)
#
# Foreign Keys
#
#  fk_rails_...  ([type_id, world_id] => post_types[id, world_id])
#  fk_rails_...  (world_id => worlds.id)
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
# TODO: Remove plain_body???
class Post < ApplicationRecord
  include NormalizesText
  include NormalizesArrays
  include Noticeable
  include ReplyUrl
  include WorldItemBroadcasts
  include V1Importing
  include Reportable

  # == Configuration ==

  NOTIFICATION_DELIVERY_DELAY = T.let(1.minute, ActiveSupport::Duration)

  # == Attributes ==

  typed_store(
    :v1_attributes,
    prefix: :v1,
    coder: ActiveRecord::TypedStore::IdentityCoder,
  ) do |s|
    s.string(:type)
    s.string(:visibility)
    s.datetime(:pinned_until)
    s.string(:quoted_post_id)
    s.string(:spotify_track_id)
  end

  encrypts :title, :plain_body

  sig { returns(T::Boolean) }
  def favorited? = favorited_at?

  sig { returns(T.nilable(String)) }
  def fun_title
    [ emoji, title ].compact.presence&.join(" ")
  end

  sig { returns(String) }
  def content
    [ fun_title, plain_body ].compact.join("\n\n")
  end

  # == Associations ==

  belongs_to :type, class_name: "PostType"
  belongs_to :world
  has_many :world_keys, through: :world, source: :keys
  has_many :world_key_recipients, through: :world, source: :key_recipients
  has_many :world_key_types, through: :world, source: :key_types
  has_many :world_post_types, through: :world, source: :post_types
  has_one :world_owner, through: :world, source: :owner

  has_many :reactions, dependent: :destroy
  has_many :reply_initiations, dependent: :destroy

  sig { returns(PostType) }
  def type!
    type or raise ActiveRecord::RecordNotFound, "Missing type"
  end

  sig { returns(World) }
  def world!
    world or raise ActiveRecord::RecordNotFound, "Missing associated world"
  end

  sig { returns(User) }
  def world_owner!
    world_owner or raise ActiveRecord::RecordNotFound, "Missing world owner"
  end

  # == Attachments

  has_rich_text :body, encrypted: true
  has_many_attached :images do |attachable|
    attachable.variant(:thumbnail, resize_to_limit: [ 800, 800 ])
  end

  # == Normalizations

  strips_text :title
  nilify_blanks :title, :emoji
  normalizes :v1_attributes, with: ->(value) { value.compact }

  # == Validations ==

  validates :type, inclusion: { in: :world_post_types }
  validates :visible_to_key_type_ids,
    inclusion: { in: :world_key_type_ids, message: "must belong to this world" }
  validates :visible_to_user_ids,
    inclusion: { in: :world_key_recipient_ids, message: "must hold a key to this world" }
  validates :hidden_from_user_ids,
    inclusion: { in: :world_key_recipient_ids, message: "must hold a key to this world" }
  validates :emoji, emoji: true, allow_nil: true
  validates :body, presence: true
  validates :images,
    processable_file: true,
    limit: { max: 4 },
    content_type: {
      with: %r{\A(image|video)/[a-z]+\z},
      spoofing_protection: true,
    },
    size: { less_than: 64.megabytes },
    unless: :v1_attributes?

  # == Hooks ==

  after_initialize :set_user_ids_to_notify,
    if: [ :new_record?, :notify_by_default? ],
    unless: :user_ids_to_notify_came_from_user?
  before_validation :chomp_rich_text_body!, if: :body?
  before_validation :filter_visible_to_key_type_ids!, if: :visible_to_key_type_ids?
  before_validation :filter_visible_to_user_ids!, if: :visible_to_user_ids?
  before_validation :filter_hidden_from_user_ids!, if: :hidden_from_user_ids?
  before_validation :filter_user_ids_to_notify!, if: :user_ids_to_notify?
  before_save :set_plain_body
  after_update :revoke_inaccessible_notifications!, if: :audience_changed?
  after_destroy :revoke_notifications!
  after_save :preserve_images_attachments_ordering, if: :images_attachments_changed?
  after_save_commit :create_notifications, if: [ :user_ids_to_notify?, :notification_selection_changed? ]
  broadcasts_world_items

  sig { override.params(report: Report).void }
  def after_reported(report)
    broadcast_world_item_update
  end

  # == Scopes ==

  scope :with_v1_attributes, -> { where.not(v1_attributes: nil) }
  scope :shared_with, ->(key_type_id:, recipient_id:) {
    where(Arel.sql(<<~SQL.squish, key_type_id:, recipient_id:))
      (
        :key_type_id = ANY(posts.visible_to_key_type_ids)
        OR :recipient_id = ANY(posts.visible_to_user_ids)
      )
      AND NOT (:recipient_id = ANY(posts.hidden_from_user_ids))
    SQL
  }
  scope :with_recipient_keys, -> {
    keys = WorldKey.arel_table
    joins(:world_keys).shared_with(key_type_id: keys[:type_id], recipient_id: keys[:recipient_id])
  }

  scope :unreported, -> {
    reported = Report.not_dismissed
      .where(reportable_type: "Post")
      .where(Report.arel_table[:reportable_id].eq(Post.arel_table[:id]))
    where.not(reported.arel.exists)
  }
  scope :visible_to, ->(user) { visible_to_recipient(user.id) }
  scope :visible_to_recipient, ->(recipient_id) {
    recipient_posts = Post.with_recipient_keys
      .where(WorldKey.arel_table[:recipient_id].eq(recipient_id))
      .select(:id)

    where(world_id: World.where(World.arel_table[:owner_id].eq(recipient_id)).select(:id))
      .or(where(id: recipient_posts).unreported)
  }
  scope :favorited, -> { where.not(favorited_at: nil) }

  # == Recipients ==

  sig { returns(ActiveRecord::Relation) }
  def recipient_ids
    Post.with_recipient_keys.where(id:).select("world_keys.recipient_id")
  end

  sig { returns(User::PrivateRelation) }
  def recipients
    User.where(id: recipient_ids)
  end

  sig { returns(User::PrivateRelation) }
  def visible_to_users
    User.where(id: visible_to_user_ids)
  end

  sig { returns(User::PrivateRelation) }
  def hidden_from_users
    User.where(id: hidden_from_user_ids)
  end

  # == Notifications ==

  sig { void }
  def revoke_inaccessible_notifications!
    visible = Post.visible_to_recipient(Notification.arel_table[:recipient_id])
    Notification.revoke_all!(notifications.where.not(noticeable_id: visible.select(:id)))
  end

  sig { returns(User::PrivateRelation) }
  def type_subscribers
    subscribed_keys = world_keys.where.not("? = ANY(world_keys.muted_post_type_ids)", type_id)
    User.where(id: subscribed_keys.select(:recipient_id))
  end

  sig { returns(User::PrivateRelation) }
  def subscribers
    return User.none if reports.not_dismissed.exists?

    audience_keys = world_keys.where(type_id: visible_to_key_type_ids)
      .or(world_keys.where(recipient_id: visible_to_user_ids))
      .where.not(recipient_id: hidden_from_user_ids)
    type_subscribers.where(id: audience_keys.select(:recipient_id))
  end

  sig { returns(User::PrivateRelation) }
  def users_to_notify
    subscribers.where(id: user_ids_to_notify)
  end

  sig { override.params(recipient: User).returns(T.nilable(Notification::Message)) }
  def notification_message(recipient:)
    if users_to_notify.include?(recipient)
      world = world!
      Notification::Message.new(
        target_url: [ world, anchor: dom_id(self) ],
        title: world.name,
        body: snippet,
        world:,
      )
    end
  end

  # == Snippets ==

  sig { returns(T.nilable(String)) }
  def title_snippet
    if (title = fun_title)
      title.strip.truncate(92)
    end
  end

  sig { returns(String) }
  def body_snippet
    plain_body.strip.truncate(120)
  end

  sig { returns(String) }
  def snippet
    [ title_snippet, body_snippet ].compact.join("\n")
  end

  sig { returns(String) }
  def card_snippet
    text = title_snippet || T.must(body_snippet.lines.first)
    text.strip.truncate(36)
  end

  # == Images ==

  sig { returns(T::Array[ActiveStorage::Attachment]) }
  def ordered_images_attachments
    if new_record?
      images.attachments.to_a
    else
      images.attachments
        .includes(:blob)
        .index_by(&:id)
        .values_at(*T.unsafe(ordered_images_attachment_ids))
        .compact
    end
  end

  sig { returns(T::Array[T.any(ActiveStorage::VariantWithRecord, ActiveStorage::Blob)]) }
  def ordered_images_thumbnails
    ordered_images_attachments.map do |attachment|
      blob = attachment.blob or next
      if blob.content_type == "image/gif"
        blob
      else
        attachment.variant(:thumbnail)
      end
    end
  end

  sig { returns(T::Array[ActiveStorage::Blob]) }
  def ordered_images_blobs
    ordered_images_attachments.filter_map(&:blob)
  end

  # == Favoriting ==

  # Toggling a favorite keeps the saved recipient exceptions intact.
  sig { returns(T::Boolean) }
  def favorite
    now = Time.current
    update_columns(favorited_at: now, updated_at: now) # rubocop:disable Rails/SkipsModelValidations
  end

  sig { returns(T::Boolean) }
  def unfavorite
    update_columns(favorited_at: nil, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
  end

  # == Visibility ==

  sig { params(user: User).returns(T::Boolean) }
  def visible_to?(user)
    Post.visible_to(user).exists?(id)
  end

  # == Methods ==

  sig { params(query: String).returns(T::Enumerator[Post]) }
  def self.search_each(query)
    pattern = /\b#{Regexp.escape(query)}/
    Enumerator.new do |yielder|
      find_each do |post|
        yielder << post if pattern.match?(post.content)
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(T::Boolean) }
  def previously_latest_post?
    world = world!
    if (latest_post_created_at = world.posts.maximum(:created_at))
      if destroyed?
        created_at > latest_post_created_at
      else
        created_at == latest_post_created_at
      end
    else
      true
    end
  end

  sig { returns(T::Boolean) }
  def images_attachments_changed?
    attachment_changes.include?("images")
  end

  # == Callbacks ==

  sig { returns(T::Boolean) }
  def audience_changed?
    saved_change_to_visible_to_key_type_ids? || saved_change_to_visible_to_user_ids? ||
      saved_change_to_hidden_from_user_ids?
  end

  sig { void }
  def set_user_ids_to_notify
    self.user_ids_to_notify = notify_by_default? ? subscribers.pluck(:id) : []
  end

  sig { void }
  def filter_visible_to_key_type_ids!
    world_key_types.reset
    self.visible_to_key_type_ids &= world_key_type_ids
  end

  sig { void }
  def filter_visible_to_user_ids!
    world_key_recipients.reset
    self.visible_to_user_ids &= world_key_recipient_ids
  end

  sig { void }
  def filter_hidden_from_user_ids!
    world_key_recipients.reset
    self.hidden_from_user_ids &= world_key_recipient_ids
  end

  sig { void }
  def filter_user_ids_to_notify!
    self.user_ids_to_notify &= subscribers.ids
  end

  sig { void }
  def chomp_rich_text_body!
    document = body.body.fragment.source
    document.children.reverse_each do |node|
      if node.text.strip.blank?
        node.remove
      else
        break
      end
    end
    self.body = document.to_html
  end

  sig { void }
  def set_plain_body
    self.plain_body = rich_text_body.to_plain_text.gsub("\n\n", "\n")
  end

  sig { void }
  def preserve_images_attachments_ordering
    update_column("ordered_images_attachment_ids", images_attachments.map(&:id)) # rubocop:disable Rails/SkipsModelValidations
  end

  sig { returns(T::Boolean) }
  def notification_selection_changed?
    saved_change_to_user_ids_to_notify? &&
      user_ids_to_notify.to_set != user_ids_to_notify_before_last_save.to_a.to_set
  end

  sig { void }
  def create_notifications
    Post.transaction do
      # Lock keys before the post, matching the order used by historical preservation.
      recipients = WorldKey.where(world_id:, recipient_id: user_ids_to_notify)
        .order(:id).lock("FOR SHARE").pluck(:recipient_id)

      # Serialize notification creation for this post across overlapping saves.
      if (post = Post.lock.find_by(id:))
        post.users_to_notify.where(id: recipients)
          .where.not(id: post.notifications.select(:recipient_id))
          .find_each do |user|
            post.notifications.create!(
              recipient: user,
              delivery_delay: NOTIFICATION_DELIVERY_DELAY,
            )
          end
      end
    end
  end
end
