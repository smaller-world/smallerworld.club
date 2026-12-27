# typed: strict
# frozen_string_literal: true

class Components::WorldInvitationAlert < Components::Base
  # == Initialization ==

  sig { params(recipient: User, worlds: T::Array[World], attributes: T.untyped).void }
  def initialize(recipient:, worlds:, **attributes)
    super(**attributes)
    @recipient = recipient
    @worlds = worlds

    primary_world, *other_worlds = worlds
    unless primary_world
      raise "Must have at least one world"
    end
    @primary_world = T.let(primary_world, World)
    @other_worlds = T.let(other_worlds, T::Array[World])
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Item(
      variant: :muted,
      role: "alert",
      **mix({ class: "@container" }, @attributes),
    ) do |item|
      item.content(class: "gap-2") do |item_content|
        item_content.title(class: "line-clamp-none") do
          "you can see #{@recipient.name}'s posts, but #{@recipient.name} can't see yours!"
        end

        if @other_worlds.none?
          button_link_to(
            [ :new, @primary_world, :invitation, recipient_id: @recipient.id ],
            size: :sm,
            variant: :default,
            class: "self-start h-auto min-h-8 whitespace-normal text-left",
            data: {
              controller: "return-to-self",
            },
          ) do |button|
            button.inline_start_icon("huge/key-02")
            span { "give #{@recipient.name} a key to your world?" }
          end
        else
          Components::Dialog() do |dialog|
            dialog.with_trigger do
              Components::Button(
                size: :sm,
                variant: :default,
                class: "self-start h-auto min-h-8 whitespace-normal text-left",
                data: { action: "dialog#open" },
              ) do |button|
                button.inline_start_icon("huge/key-02")
                span { "give #{@recipient.name} a key to your world?" }
              end
            end
            dialog.with_content do |dialog_content|
              dialog_content.header do |dialog_header|
                dialog_header.title do
                  "give #{@recipient.name} a key to your world!"
                end
              end

              dialog_content.scrollbody(class: "flex flex-col gap-3") do
                p(class: "text-sm text-muted-foreground") do
                  "pick the world you'd like to invite #{@recipient.name} to:"
                end
                Components::ItemGroup() do |item_group|
                  @worlds.each do |world|
                    item_group.item(
                      element: :a,
                      href: url_for([ :new, world, :invitation, recipient_id: @recipient.id ]),
                      variant: :muted,
                      size: :sm,
                      data: {
                        controller: "return-to-self",
                      },
                    ) do |item|
                      item.media(variant: :image, class: "size-14 rounded-world-icon") do
                        image_tag(world.page_icon_variant)
                      end
                      item.content do |item_content|
                        item_content.title(class: "text-base font-heading") do
                          world.name
                        end
                        if (blurb = world.blurb)
                          item_content.description(class: "text-xs") do
                            blurb
                          end
                        end
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end
