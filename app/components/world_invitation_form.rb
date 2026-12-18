# typed: strict
# frozen_string_literal: true

class Components::WorldInvitationForm < Components::Base
  # == Initialization ==

  sig do
    params(
      invitation: WorldInvitation,
      return_url: T.nilable(String),
      attributes: T.untyped,
    ).void
  end
  def initialize(invitation:, return_url: nil, **attributes)
    super(**attributes)
    @invitation = invitation
    @return_url = return_url

    @recipient = T.let(@invitation.recipient!, User)
  end

  # == Template ==

  sig { override.void }
  def view_template
    world = @invitation.world!
    Components::Form(
      @invitation,
      action: @invitation.new_record? ? world_invitations_path(world) : @invitation,
      vibrate_on_submit: true,
      **@attributes,
    ) do |form|
      if @return_url
        input(type: "hidden", name: "return_to", value: @return_url)
      end
      if @invitation.new_record?
        form.Field(:recipient_id).hidden
      end

      Components::FieldSet(class: "gap-2") do |field_set|
        field_set.legend(variant: :label, class: "mb-2") do
          "pick a key to give to #{@recipient.name}"
        end
        form.Field(:key_type_id).radios(world.key_types.alphabetical) do |choice|
          div(class: "flex items-center gap-1") do
            choice.label(
              class: "cursor-pointer has-data-checked:border-key-foreground",
              data: { key_color: choice.item.color },
            ) do
              Components::Field(orientation: :horizontal, invalid: form.invalid?(:key_type_id)) do |field|
                Icon("huge/key-02", class: "size-4 text-key-foreground")
                field.content do
                  field.title(class: "text-xs text-key-foreground text-center text-balance") do
                    choice.item.name
                  end
                end
                choice.input(invalid: form.invalid?(:key_type_id))
              end
            end
            button_link_to(
              "edit",
              [ :edit, choice.item ],
              size: :sm,
              class: "text-muted-foreground",
              data: {
                controller: "return-to-self",
              },
            )
          end
        end
        form.error_for(:key_type_id)
      end

      form.submit do |button|
        if @invitation.new_record?
          button.inline_start_icon("huge/mail-send-01")
          span { "send invitation" }
        else
          button.inline_start_icon("huge/floppy-disk")
          span { "save changes" }
        end
      end
    end
  end
end
