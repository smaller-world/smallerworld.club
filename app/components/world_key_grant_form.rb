# typed: strict
# frozen_string_literal: true

class Components::WorldKeyGrantForm < Components::Base
  # == Initialization ==

  sig do
    params(
      grant: WorldKeyGrant,
      attributes: T.untyped,
    ).void
  end
  def initialize(grant:, **attributes)
    super(**attributes)
    @grant = grant

    @world = T.let(grant.world, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Form(
      @grant,
      action: [ :new, @world, :key_grant ],
      method: :get,
      **mix(
        {
          class: "world-key-grant-form",
          data: {
            controller: "submit",
          },
        },
        @attributes,
      ),
    ) do |form|
      Components::FieldSet(class: "gap-6") do |field_set|
        field_set.legend(class: "text-center text-balance mb-2") do
          "pick a key to give to your friend"
        end
        field_set.description(class: "text-center text-balance") do
          "keys control what a friend can see on your world"
        end
        form.Field(:key_type_id).radios(
          @world.key_types.alphabetical,
          id: "world_key_grant_key_types_#{@world.id}",
          data: { turbo_permanent: true },
          class:
            if @world.key_types.size.even?
              "grid-cols-[min-content_min-content] place-content-center"
            else
              "flex flex-wrap justify-center"
            end,
        ) do |choice|
          choice.label(
            class: "size-28 cursor-pointer has-data-checked:border-key-foreground",
            data: {
              key_color: choice.item.color,
            },
          ) do
            Components::Field(class: "w-auto my-auto items-center") do |field|
              Icon("huge/key-02", class: "size-6 text-key-foreground")
              field.content(class: "items-center") do
                field.title(class: "text-xs text-key-foreground text-center") do
                  choice.item.name
                end
              end
              choice.input(
                name: "key_type_id",
                class: "visually-hidden",
                input: { data: { action: "submit#request" } },
              )
            end
          end
        end
        form.error_for(:key_type_id, class: "text-center")
        edit_key_types_button
      end

      if @grant.errors.empty? && (key_type_id = @grant.key_type_id)
        invitation(key_type_id:)
      end
    end
  end

  private

  # == Helpers ==

  sig { void }
  def edit_key_types_button
    Components::DropdownMenu(class: "self-center") do |menu|
      menu.with_trigger_button(variant: :secondary, size: :xs) do |button|
        button.inline_start_icon("huge/settings-01")
        span { "edit key types" }
      end
      menu.with_content(anchor: :bottom, class: "w-fit") do |menu_content|
        menu_content.group do
          @world.key_types.alphabetical.find_each do |key_type|
            menu_content.link_item_to(
              [ :edit, key_type ],
              class: "text-key-foreground",
              data: {
                controller: "return-to-self",
                key_color: key_type.color,
              },
            ) do
              Icon("huge/key-02")
              span do
                span(class: "text-muted-foreground group-focus/dropdown-menu-item:text-primary") { "edit " }
                plain(key_type.name)
              end
            end
          end
        end
        menu_content.separator
        menu_content.group do
          menu_content.link_item_to(
            [ :new, @world, :key_type ],
            data: {
              controller: "return-to-self",
            },
          ) do
            Icon("huge/plus-sign-square")
            span { "create a new key type" }
          end
        end
      end
    end
  end

  sig { params(key_type_id: String).void }
  def invitation(key_type_id:)
    url = grant_url(key_type_id:)

    section(class: "world-key-grant-form-invitation") do
      Components::Badge(class: "self-center") do
        "now, get your friend to scan this qr code:"
      end
      qr_code(url)
      div(class: "self-center flex flex-col gap-3 max-w-xs") do
        div(class: "flex items-center gap-3") do
          Components::Separator(class: "flex-1 shrink")
          span(class: "text-xs text-muted-foreground") { "or" }
          Components::Separator(class: "flex-1 shrink")
        end
        Components::Button(
          type: :button,
          variant: :secondary,
          size: :xs,
          class: "world-key-grant-form-copy-invite-link-button self-center",
          data: {
            controller: "clipboard flash-text",
            clipboard_copy_value: url,
            flash_text_content_value: "invite link copied!",
            action: "clipboard#copy clipboard:copied->flash-text#flash",
          },
        ) do |button|
          button.inline_start_icon("huge/link-01")
          span(data: { flash_text_target: "container" }) do
            "copy invite link"
          end
        end
        if (key_type = @grant.key_type)
          p(class: "world-key-grant-form-invite-link-warning") do
            plain("anyone with this link will be able to join your world as ")
            span(class: "text-key-foreground", data: { key_color: key_type.color }) do
              key_type.name
            end
            plain("!")
          end
        end
      end
    end
  end

  sig { params(url: String).void }
  def qr_code(url)
    qr_code = RQRCode::QRCode.new(url)
    svg = qr_code.as_svg(use_path: true, viewbox: true, color: :currentColor)

    div(class: "relative", data: {
      controller: "scroll-into-focus",
      slot: "grant-qr-code",
    }) do
      raw(safe(svg)) # rubocop:disable Rails/OutputSafety
      div(class: "absolute inset-0 flex items-center justify-center") do
        div(class: "bg-background flex items-center rounded-world-icon size-17 p-2.5") do
          image_tag(
            "logo.png",
            alt: "",
            class: "flex-1",
          )
        end
      end
    end
  end

  sig { params(key_type_id: String).returns(String) }
  def grant_url(key_type_id:)
    grant_message = WorldKey.grant_message(key_type_id:)
    shortlinked_url_helpers.world_key_grant_url(grant_message:)
  end
end
