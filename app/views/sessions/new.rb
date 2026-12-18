# typed: strict
# frozen_string_literal: true

class Views::Sessions::New < Views::Base
  include Phlex::Rails::Helpers::Pluralize

  # == Initialization ==

  sig { params(verification_request: PhoneNumberVerificationRequest).void }
  def initialize(verification_request:)
    super()
    @verification_request = verification_request
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(
      container_size: "calc(var(--spacing) * 90)",
      title: ("sign in to smaller world" unless hotwire_native_app?),
      class: "bg-muted [&_.flash]:bg-background",
      disable_cache: true,
    ) do |app_layout|
      app_layout.with_head do
        # JS for Cloudflare Turnstile
        link(rel: "preconnect", href: "https://challenges.cloudflare.com")
        script(
          src: "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit&onload=onTurnstileLoad",
          async: true,
          defer: true,
        )
      end

      app_layout.page_container(class: "flex-1 w-full justify-center") do
        Components::Card(class: "overflow-visible") do |card|
          card.header(class: "flex flex-col items-center gap-y-3") do
            image_tag("logo.png", class: "size-10")
            card.title(class: "text-lg text-center") do
              plain("sign in to ")
              span(class: "font-semibold") do
                SmallerWorld.application.site_name
              end
            end
          end
          card.content do
            Components::PhoneNumberVerificationForm(
              verification_request: @verification_request,
            )
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { params(text: String).void }
  def highlighted(text)
    span(class: "text-foreground/75 text-nowrap") do
      text
    end
  end
end
