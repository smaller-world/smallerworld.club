# typed: strict
# frozen_string_literal: true

# rubocop:disable Layout/LineLength, Lint/RedundantCopDisableDirective
# == Schema Information
#
# Table name: users
#
#  id                                 :uuid             not null, primary key
#  app_last_visited_at                :timestamptz
#  email_address                      :string
#  email_address_confirmation_sent_at :timestamptz
#  email_address_confirmed_at         :timestamptz
#  has_v1_account                     :boolean          default(FALSE), not null
#  name                               :string           not null
#  phone_number                       :string           not null
#  time_zone_name                     :string           not null
#  unconfirmed_email_address          :string
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#
# Indexes
#
#  index_users_on_email_addresses_case_insensitive  (lower((email_address)::text)) UNIQUE WHERE (email_address IS NOT NULL)
#  index_users_on_name                              (name)
#  index_users_on_phone_number                      (phone_number) UNIQUE
#
# rubocop:enable Layout/LineLength, Lint/RedundantCopDisableDirective
class User < ApplicationRecord
  extend FriendlyId
  include PgSearch::Model
  include NormalizesText
  include NormalizesPhoneNumber
  include HasTimeZone
  include Reportable

  # == Constants ==

  NAME_MAX_LENGTH = 22

  # == FriendlyId ==

  friendly_id :phone_number, use: :slugged, slug_column: :phone_number

  sig { override.returns(String) }
  def to_param
    id
  end

  # == Attributes ==

  sig { returns(Phonelib::Phone) }
  def parsed_phone_number
    Phonelib.parse(phone_number)
  end

  sig { returns(String) }
  def interpreted_first_name
    name.split(" ").first || name
  end

  sig { returns(String) }
  def unconfirmed_email_address!
    unconfirmed_email_address or
      raise ApplicationError, "Missing unconfirmed email address"
  end

  # == Admin ==

  sig { returns(T::Boolean) }
  def admin?
    SmallerWorld.application.admin_phone_numbers.include?(phone_number)
  end

  # == Test User ==

  sig { returns(User) }
  def self.test_user
    phone_number = Rails.application.credentials.test_user!.phone_number!

    find_or_create_by!(phone_number:) do |user|
      user.name = "test user"
      user.email_address = "testuser@smallerworld.club"
      user.time_zone_name = "America/Toronto"
      user.owned_worlds.build(
        name: "tester's world",
        icon: Rails.root.join("app/assets/images/yumcat.png"),
      )
    end
  end

  # == Associations ==

  has_one :registration,
    foreign_key: :created_user_id,
    inverse_of: :created_user,
    dependent: :nullify
  has_many :sessions, dependent: :destroy
  has_many :owned_worlds,
    class_name: "World",
    inverse_of: :owner,
    foreign_key: :owner_id,
    dependent: :destroy
  has_many :posts, through: :owned_worlds
  has_many :reactions,
    inverse_of: :reactor,
    foreign_key: :reactor_id,
    dependent: :destroy
  has_many :reply_initiations,
    inverse_of: :replier,
    foreign_key: :replier_id,
    dependent: :destroy
  has_many :devices,
    inverse_of: :owner,
    foreign_key: :owner_id,
    dependent: :destroy

  has_many :world_cards,
    class_name: "Deprecated::WorldCard",
    inverse_of: :cardholder,
    foreign_key: :cardholder_id,
    dependent: :destroy

  has_many :received_notifications,
    class_name: "Notification",
    inverse_of: :recipient,
    foreign_key: :recipient_id,
    dependent: :destroy
  has_many :received_world_invitations,
    class_name: "WorldInvitation",
    inverse_of: :recipient,
    foreign_key: :recipient_id,
    dependent: :nullify

  has_many :world_keys,
    dependent: :destroy,
    inverse_of: :recipient,
    foreign_key: :recipient_id
  has_many :accessible_worlds,
    -> { distinct },
    through: :world_keys,
    source: :world
  has_many :accessible_world_owners,
    -> { distinct },
    through: :world_keys,
    source: :world_owner

  has_many :reflections, inverse_of: :author, dependent: :destroy

  sig { returns(WorldInvitation::PrivateAssociationRelation) }
  def world_invitations
    received_world_invitations
      .or(WorldInvitation.where(recipient_phone_number: phone_number))
  end

  sig { returns(T.nilable(String)) }
  def primary_world_id
    owned_worlds.chronological.pick(:id)
  end

  sig { params(recipient: User).returns(World::PrivateAssociationRelation) }
  def owned_worlds_without_key_or_invitation_for(recipient)
    owned_worlds
      .where.not(id: WorldKey.where(recipient:).select(:world_id))
      .where.not(id: WorldInvitation.pending_acceptance.where(recipient:).select(:world_id))
      .chronological
  end

  sig { params(world: World).returns(User::PrivateAssociationRelation) }
  def accessible_world_owners_without_key_for(world)
    accessible_world_owners.where.not(id: world.keys.select(:recipient_id))
  end

  # == Normalizations ==

  strips_text :name, :unconfirmed_email_address
  normalizes_phone_number :phone_number

  # == Validations ==

  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }
  validates :phone_number,
    presence: true,
    uniqueness: { message: "already registered" },
    phone: { possible: true, types: :mobile, extensions: false }
  validates :email_address, :unconfirmed_email_address, email: true, allow_nil: true
  validates :email_address,
    uniqueness: { case_sensitive: false },
    allow_nil: true
  validates :email_address, presence: true, unless: :unconfirmed_email_address?, on: :create
  validates_time_zone_name

  # == Hooks ==

  before_save :clear_unconfirmed_email_address_if_same_as_confirmed,
    if: :unconfirmed_email_address?
  before_save :clear_email_address_confirmation_timestamps,
    if: [ :unconfirmed_email_address?, :unconfirmed_email_address_changed? ]
  before_create :set_has_v1_account, unless: -> { SmallerWorld.application.v1_checks_disabled? }
  after_destroy :remove_post_visibility_exceptions
  after_commit :deliver_email_address_confirmation_later,
    if: [
      :unconfirmed_email_address?,
      :saved_change_to_unconfirmed_email_address?,
    ]

  # == Scopes ==

  scope :alphabetical, -> () {
    order(:name)
  }

  # == Search ==

  pg_search_scope :search,
    against: [ :name ],
    using: {
      tsearch: {
        websearch: true,
      },
    }

  # == Notifications ==

  sig do
    returns(T.any(
      Notification::PrivateAssociationRelation,
      Notification::PrivateCollectionProxy,
    ))
  end
  def notifications_received_since_app_last_visited
    if (visited_at = app_last_visited_at)
      received_notifications.active.where("created_at > ?", visited_at)
    else
      received_notifications.active
    end
  end

  sig { returns(T::Boolean) }
  def has_pending_notifications?
    notifications_received_since_app_last_visited.any?
  end

  sig { void }
  def clear_badge_counts
    notification = DevicePushNotification.new(badge: 0, high_priority: false)
    devices.notifiable.find_each do |device|
      device.push(notification)
    end
  end

  sig { returns(T.any(ClearUserBadgeCountsJob, FalseClass)) }
  def clear_badge_counts_later
    ClearUserBadgeCountsJob.perform_later(self)
  end

  # == Email Address Confirmation ==

  generates_token_for :email_address_confirmation, expires_in: 1.week do
    unconfirmed_email_address
  end

  sig { returns(String) }
  def generate_email_address_confirmation_token
    unless unconfirmed_email_address
      raise ApplicationError, "Missing unconfirmed email address"
    end

    generate_token_for(:email_address_confirmation)
  end

  sig { params(token: String).returns(User) }
  def self.find_by_email_address_confirmation_token!(token)
    find_by_token_for!(:email_address_confirmation, token)
  end

  sig { void }
  def confirm_email_address!
    email_address = unconfirmed_email_address!
    transaction do
      # Reclaim the address from any other user who previously confirmed it. The
      # confirmation token proves ownership, so the most recent confirmation wins.
      User.where.not(id:)
        .where("LOWER(email_address) = LOWER(?)", email_address)
        .update_all( # rubocop:disable Rails/SkipsModelValidations
          email_address: nil,
          email_address_confirmed_at: nil,
          updated_at: Time.current,
        )
      update!(
        email_address:,
        email_address_confirmed_at: Time.current,
        unconfirmed_email_address: nil,
      )
    end
  end

  sig { void }
  def unconfirm_email_address!
    update!(
      unconfirmed_email_address: email_address,
      email_address: nil,
      email_address_confirmed_at: nil,
    )
  end

  sig { void }
  def deliver_email_address_confirmation!
    AccountMailer.email_address_confirmation(user: self).deliver_now
    update!(email_address_confirmation_sent_at: Time.current)
  end

  sig { params(options: T.untyped).returns(DeliverUserEmailAddressConfirmationJob) }
  def deliver_email_address_confirmation_later(**options)
    DeliverUserEmailAddressConfirmationJob.set(**options).perform_later(self)
  end

  # == Methods ==

  sig { params(phone_number: String).returns(T.nilable(User)) }
  def self.find_by_phone_number(phone_number)
    phone_number = User.normalize_value_for(:phone_number, phone_number)
    find_by(phone_number:)
  end

  sig { returns(String) }
  def default_world_name
    "#{interpreted_first_name}'s world"
  end

  sig { params(platform: Symbol, message: String, native: T::Boolean).returns(String) }
  def dm_url(platform:, message:, native: false)
    escaped_message = CGI.escapeURIComponent(message)
    case platform
    when :sms
      "sms:#{phone_number}?body=#{escaped_message}"
    when :whatsapp
      "https://wa.me/#{phone_number}?text=#{escaped_message}"
    when :telegram
      if native
        "tg://msg?to=#{phone_number}&text=#{escaped_message}"
      else
        "https://t.me/#{phone_number}?text=#{escaped_message}"
      end
    else
      raise ArgumentError, "Unsupported platform: #{platform.inspect}"
    end
  end

  sig { returns(TrueClass) }
  def record_app_visit!
    has_badge_count = has_pending_notifications?
    update!(app_last_visited_at: Time.current).tap do
      clear_badge_counts_later if has_badge_count
    end
  end

  sig { returns(T.nilable(V1::User)) }
  def v1_user
    V1::User.find_by(phone_number:)
  end

  sig { returns(T::Boolean) }
  def link_v1_account!
    return true if has_v1_account?
    if V1::User.exists?(phone_number:)
      update!(has_v1_account: true)
    else
      false
    end
  end

  private

  # == Callbacks ==

  sig { void }
  def remove_post_visibility_exceptions
    Post.where("? = ANY(posts.visible_to_user_ids) OR ? = ANY(posts.hidden_from_user_ids)", id, id)
      .update_all([ <<~SQL.squish, id, id ]) # rubocop:disable Rails/SkipsModelValidations
        visible_to_user_ids = array_remove(posts.visible_to_user_ids, ?::uuid),
        hidden_from_user_ids = array_remove(posts.hidden_from_user_ids, ?::uuid)
      SQL
  end

  sig { void }
  def set_has_v1_account
    if V1::User.exists?(phone_number:)
      self.has_v1_account = true
    end
  end

  sig { void }
  def clear_unconfirmed_email_address_if_same_as_confirmed
    if unconfirmed_email_address == email_address
      self.unconfirmed_email_address = nil
    end
  end

  sig { void }
  def clear_email_address_confirmation_timestamps
    self.email_address_confirmation_sent_at = nil
    self.email_address_confirmed_at = nil
  end
end
