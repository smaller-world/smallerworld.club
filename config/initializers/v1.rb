# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Configuration ==

  config.x.v1.checks_disabled = Rails.env.test?
  config.x.v1.url = "https://old.smallerworld.club"
  config.x.v1.posts_import_limit = Rails.env.production? ? 20 : 5

  # == Helpers ==

  sig { returns(String) }
  def v1_url = config.x.v1.url

  sig { returns(T::Boolean) }
  def v1_checks_disabled? = config.x.v1.checks_disabled

  sig { returns(Integer) }
  def v1_posts_import_limit = config.x.v1.posts_import_limit
end
