# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Configuration ==

  config.x.site.name = "smaller world"
  config.x.site.tagline = "a place to share your feelings with friends"
  config.x.email_disclaimer =
    "we will only email you about important announcements. we will not spam you or " \
      "send you marketing emails."

  # == Helpers ==

  sig { returns(String) }
  def site_name = config.x.site.name

  sig { returns(String) }
  def site_tagline = config.x.site.tagline

  sig { returns(String) }
  def email_disclaimer = config.x.email_disclaimer
end
