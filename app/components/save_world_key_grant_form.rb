# typed: strict
# frozen_string_literal: true

class Components::SaveWorldKeyGrantForm < Components::Base
  # == Initialization ==

  sig do
    params(
      verified_grant: VerifiedWorldKeyGrant,
      invitation: WorldInvitation,
      saved: T::Boolean,
      attributes: T.untyped,
    ).void
  end
  def initialize(verified_grant:, invitation:, saved: false, **attributes)
    super(**attributes)
    @verified_grant = verified_grant
    @invitation = invitation
    @saved = saved
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @invitation,
      id: "save_world_key_grant_form",
      action: save_world_key_grant_path(grant_message: @verified_grant.grant_message),
      method: :post,
      **@attributes,
    ) do |form|
      Components::Card(size: :sm, class: "max-w-sm mx-auto w-full") do |card|
        card.header do
          card.title do
            "it looks like you're not on the app yet!"
          end
          card.description do
            "add your phone #, and we'll save this invitation to your account—you'll " \
              "see it when you sign in to the app :)"
          end
        end
        card.content(class: "flex flex-col gap-2.5 pb-1") do
          form.wrapped(
            form.field(:recipient_phone_number).phone_number(
              placeholder: "your phone #",
              disabled: @saved,
            ),
            label: false,
            error: { class: "text-center" },
          )

          if @saved
            p(class: "text-center text-balance leading-tight") do
              "thanks! your invitation has been saved to your account."
            end
            button_link_to(
              "next, download the app!",
              install_path,
              variant: :default,
              icon: "huge/download-square-02",
              class: "self-center",
              data: { turbo: false },
            )
          else
            div(class: "flex flex-col items-center") do
              form.submit do |button|
                button.inline_start_icon("huge/bookmark-02")
                span { "save my invitation to my account!" }
              end
            end
          end
        end
      end
    end
  end
end
