# typed: strict
# frozen_string_literal: true

class Views::WorldInvitations::Edit < Views::Base
  # == Initialization ==

  sig { params(invitation: WorldInvitation).void }
  def initialize(invitation:)
    super()
    @invitation = invitation
    @world = T.let(invitation.world!, World)
    @recipient = T.let(invitation.recipient!, User)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "edit invitation") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do
        button_back_to("your friends", [ @world, :keys ], variant: :secondary)
      end

      app_layout.page_container(class: "max-w-md") do
        Components::Item(
          variant: :muted,
          size: :xs,
          class: "gap-3 pr-3.5",
        ) do |item|
          item.media do
            div(class: "relative") do
              image_tag(
                @world.page_icon_variant,
                class: "world-icon",
                data: { world_icon_size: "xs" },
              )
              div(class: "absolute inset-0 flex items-center justify-center") do
                Icon("huge/key-02", class: "size-6 text-white")
              end
            end
          end
          item.content do |item_content|
            item_content.title do
              "#{@recipient.name}'s invitation"
            end
            item_content.description(class: "text-xs") do
              plain("you invited #{@recipient.name} to your world on ")
              local_time(@world.created_at, class: "lowercase")
            end
          end
        end

        div(class: "flex flex-col gap-0.5") do
          Components::WorldInvitationForm(invitation: @invitation)
          Components::ConfirmDeleteButton(
            url: @invitation,
            variant: :link,
            confirm_label: "really cancel",
            class: "self-center text-muted-foreground",
          ) do
            "cancel invitation"
          end
        end
      end
    end
  end
end
