# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Configuration ==

  config.x.telnyx.api_key = credentials.telnyx!.api_key!
  config.x.telnyx.phone_number = Phonelib::Phone.new(credentials.telnyx!.phone_number!).to_s

  # == Helpers ==

  sig { returns(Telnyx::Client) }
  def telnyx_client
    @telnyx_client ||= T.let(
      Telnyx::Client.new(api_key: config.x.telnyx_api_key),
      T.nilable(Telnyx::Client),
    )
  end

  sig { returns(String) }
  def telnyx_phone_number = config.x.telnyx.phone_number
end
