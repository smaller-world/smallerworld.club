# typed: strict
# frozen_string_literal: true

class WorldKeyTypesReview
  extend T::Sig
  include ActiveModel::Model
  include ActiveModel::Attributes

  # == Attributes ==

  sig { returns(World) }
  attr_reader :world

  attribute :share_past_posts_with_all_key_types, :boolean, default: false

  sig { returns(T::Hash[String, T::Hash[String, T.untyped]]) }
  attr_accessor :keys_attributes

  # == Initialization ==

  sig { params(attributes: T.untyped, world: World).void }
  def initialize(attributes = {}, world:)
    @world = world
    @keys_attributes = T.let({}, T::Hash[String, T::Hash[String, T.untyped]])
    super(attributes)
  end

  # == Validations ==

  validate :validate_keys_attributes

  # == Methods ==

  delegate :keys, to: :world

  sig { params(key: WorldKey).returns(String) }
  def selected_type_id_for(key)
    submitted = keys_attributes.values.find { |attributes| attributes["id"] == key.id }
    type_id = submitted&.[]("type_id")
    type_id.is_a?(String) && type_id.present? ? type_id : key.type_id
  end

  private

  # == Validations ==

  sig { void }
  def validate_keys_attributes
    rows = keys_attributes.values
    return if rows.all? { |row| valid_key_attributes?(row) } && rows.pluck("id").uniq.size == rows.size

    errors.add(:keys_attributes, "choose one key type for each friend")
  end

  sig { params(row: T.untyped).returns(T::Boolean) }
  def valid_key_attributes?(row)
    return false unless row.is_a?(Hash)
    return false unless (row.keys - %w[id type_id preserve_historical_access]).empty?

    %w[id type_id].all? do |field|
      value = row[field]
      value.is_a?(String) && value.present?
    end
  end
end
