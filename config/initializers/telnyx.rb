# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Helpers ==

  sig { returns(Telnyx::Client) }
  def telnyx_client
    @telnyx_client ||= T.let(
      Telnyx::Client.new(api_key: credentials.telnyx!.api_key!),
      T.nilable(Telnyx::Client),
    )
  end

  sig { returns(String) }
  def telnyx_phone_number
    @telnyx_phone_number ||= T.let(
      Phonelib::Phone.new(credentials.telnyx!.phone_number!).to_s,
      T.nilable(String),
    )
  end
end
