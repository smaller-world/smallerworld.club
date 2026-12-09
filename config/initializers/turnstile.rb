# typed: strict
# frozen_string_literal: true

# Cloudflare Turnstile server-side test secret keys.
# See: https://developers.cloudflare.com/turnstile/troubleshooting/testing/
TURNSTILE_TEST_SECRET_KEY = "1x0000000000000000000000000000000AA"
TURNSTILE_TEST_SITE_KEY = "1x00000000000000000000AA"

class SmallerWorld::Application
  # == Helpers ==

  sig { returns(String) }
  def turnstile_site_key
    if Rails.env.production?
      credentials.turnstile!.site_key!
    else
      TURNSTILE_TEST_SITE_KEY
    end
  end

  sig { returns(String) }
  def turnstile_secret_key
    if Rails.env.production?
      credentials.turnstile!.secret_key!
    else
      TURNSTILE_TEST_SECRET_KEY
    end
  end

  sig { returns(Turnstile::Client) }
  def turnstile_client
    @turnstile_client ||= T.let(
      Turnstile::Client.new(secret_key: turnstile_secret_key),
      T.nilable(Turnstile::Client),
    )
  end

  sig { void }
  def invalidate_turnstile_client!
    @turnstile_client = nil
  end
end

# Invalidate memoized value after hot-reload
Rails.application.reloader.to_complete do
  SmallerWorld.application.invalidate_turnstile_client!
end
