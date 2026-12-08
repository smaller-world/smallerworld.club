# typed: strict
# frozen_string_literal: true

class Views::WorldInvitations::New < Views::Base
  # == Initialization ==

  sig { params(invitation: WorldInvitation, return_url: T.nilable(String)).void }
  def initialize(invitation:, return_url:)
    super()
    @invitation = invitation
    @return_url = return_url
    @world = T.let(invitation.world!, World)
    @recipient = T.let(invitation.recipient!, User)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(
      page_title: "invite #{@recipient.name} to your world",
    ) do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        if @return_url
          navigation_bar.button_link_to("back", @return_url, icon: "huge/link-backward")
        else
          navigation_bar.button_back_to("your friends", [ @world, :keys ])
        end
      end

      app_layout.page_container(class: "max-w-md") do
        Components::WorldInvitationForm(
          invitation: @invitation,
          return_url: @return_url,
        )
      end
    end
  end
end
