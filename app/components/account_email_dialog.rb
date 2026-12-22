# typed: strict
# frozen_string_literal: true

class Components::AccountEmailDialog < Components::Base
  # == Initialization ==

  sig { params(current_user: User, attributes: T.untyped).void }
  def initialize(current_user:, **attributes)
    super(**attributes)
    @current_user = current_user
  end

  # == Template ==

  sig { override.params(content: T.nilable(T.proc.params(dialog: Components::Dialog).void)).void }
  def view_template(&content)
    Components::Dialog(open: true, **@attributes) do |dialog|
      dialog.with_content(class: "gap-4", aria: {
        labelledby: "account_email_dialog_title",
      }) do |dialog_content|
        dialog_content.header do |dialog_header|
          dialog_header.title(
            id: "account_email_dialog_title",
            class: "leading-tight",
          ) do
            "can we have your email address pweeeease?"
          end
        end
        dialog_content.scrollbody(class: "flex flex-col gap-4") do
          div(class: "space-y-3") do
            p do
              "so basically adam told me that he'd like to be able to email people " \
                "when we have important updates and stuff."
            end
            p do
              "and i was like—can we just text people?? we already have y'alls " \
                "phone #s on file..."
            end
            p do
              plain("but he insisted and told me: ")
              span(class: "italic") do
                "but then i have to reach out manually to everyone on my personal # " \
                  "and when i did that to invite people to the smaller world reunion " \
                  "it took like 2 hours, i can't keep doing that"
              end
            end
            p { "and so i would like to appeal to you, the user..." }
          end
          Components::Form(
            @current_user,
            action: account_path,
            vibrate_on_submit: true,
            class: "gap-4",
          ) do |form|
            form.wrapped(
              form.field(:unconfirmed_email_address).email(
                placeholder: "email@example.com",
                required: true,
                autocomplete: "email",
              ),
              label: "please give us your email!!",
            )
            div(class: "flex flex-col gap-1") do
              form.submit do |button|
                button.inline_start_icon("huge/floppy-disk")
                span { "save account email" }
              end
              Components::Button(
                type: :button,
                variant: :link,
                size: :xs,
                class: "self-center text-muted-foreground underline",
                data: {
                  action: "dialog#close",
                },
              ) do
                "not right now >:("
              end
            end
          end
        end
      end
      yield(dialog) if block_given?
    end
  end
end
