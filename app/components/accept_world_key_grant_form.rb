# typed: strict
# frozen_string_literal: true

class Components::AcceptWorldKeyGrantForm < Components::Base
  # == Initialization ==

  sig do
    params(verified_grant: VerifiedWorldKeyGrant, world_key: WorldKey, attributes: T.untyped).void
  end
  def initialize(verified_grant:, world_key:, **attributes)
    super(**attributes)
    @verified_grant = verified_grant
    @world_key = world_key
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @world_key,
      id: "accept_world_key_grant_form",
      action: accept_world_key_grant_path(grant_message: @verified_grant.grant_message),
      method: :post,
      **@attributes,
    ) do |form|
      div(class: "flex flex-col items-center") do
        form.submit(size: :lg) do |button|
          button.inline_start_icon("huge/door-01")
          span { "enter #{@world_key.world!.name}" }
        end
      end
    end
  end
end
