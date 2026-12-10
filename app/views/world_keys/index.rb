# typed: strict
# frozen_string_literal: true

class Views::WorldKeys::Index < Views::Base
  include Phlex::Rails::Helpers::Pluralize

  # == Initialization ==

  sig { params(current_user: User, world: World).void }
  def initialize(current_user:, world:)
    super()
    @current_user = current_user
    @world = world

    @invitable_users = T.let(
      @current_user.accessible_world_owners_without_key_for(@world),
      User::PrivateAssociationRelation,
    )
    @world_keys_by_type_id = T.let(
      @world.keys.eager_load(:recipient).merge(User.alphabetical).group_by(&:type_id),
      T::Hash[String, T::Array[WorldKey]],
    )
    @key_types = T.let(
      @world.key_types.where(id: @world_keys_by_type_id.keys).alphabetical,
      WorldKeyType::PrivateAssociationRelation,
    )
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "your friends") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        navigation_bar.button_back_to(@world.name, @world)
        navigation_bar.button_link_to(
          "key types",
          [ @world, :key_types ],
          icon: "huge/settings-01",
          data: {
            controller: "button-bridge",
            bridge_ios_image: "gearshape.fill",
            bridge_android_image: "settings",
          },
        )
      end

      turbo_stream_from(@world, :keys, hidden: true)

      app_layout.page_container(class: "max-w-md") do
        if @invitable_users.any?
          invitations_callout
        end

        Components::Item(
          element: :a,
          href: url_for([ :new, @world, :key_grant, only_path: true ]),
          variant: :outline,
          size: :sm,
          class: "border-dashed",
        ) do |item|
          item.media(variant: :icon) do
            Icon("huge/user-add-01")
          end
          item.content(class: "gap-0") do |item_content|
            item_content.title do
              "invite a friend to your world"
            end
          end
        end

        if @key_types.any?
          @key_types.each do |key_type|
            world_keys = @world_keys_by_type_id.fetch(key_type.id)
            div(class: "flex flex-col i gap-2") do
              h2(
                class: "text-key-foreground inline-flex items-center gap-1.5 text-sm",
                data: { key_color: key_type.color },
              ) do
                Icon("huge/key-02")
                span { key_type.name }
              end
              Components::ItemGroup() do |item_group|
                world_keys.each do |world_key|
                  world_key_item(world_key)
                end
              end
            end
          end
        else
          Components::Empty() do |empty|
            empty.header(class: "gap-0") do
              empty.media do
                span(class: "font-emoji text-xl leading-none", aria: { hidden: "true" }) { "😪" }
              end
              empty.title(class: "flex flex-col gap-2") do
                span { "nobody has access to your world!" }
              end
              empty.description do
                "you haven't added any friends yet"
              end
            end
            empty.content do
              button_link_to(
                "invite a friend to your world",
                [ :new, @world, :key_grant ],
                variant: :default,
                icon: "huge/user-add-01",
              )
            end
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(T::Hash[String, WorldInvitation]) }
  def pending_invitations_by_recipient_id
    @pending_invitations_by_recipient_id ||= T.let(
      @world.invitations.pending_acceptance.where(recipient: @invitable_users)
        .index_by do |invitation|
          T.must(invitation.recipient_id)
        end,
      T.nilable(T::Hash[String, WorldInvitation]),
    )
  end

  sig { params(recipient: User).returns(T.nilable(WorldInvitation)) }
  def pending_invitation_for(recipient:)
    pending_invitations_by_recipient_id[recipient.id]
  end

  sig { params(world_key: WorldKey).void }
  def world_key_item(world_key)
    recipient = world_key.recipient!
    Components::Item(
      variant: :muted,
      size: :xs,
      role: "listitem",
      class: "flex-nowrap",
    ) do |item|
      item.content(class: "flex-row items-center gap-2") do |item_content|
        item_content.title do
          recipient.name
        end
      end

      item.actions do
        button_link_to(
          "edit",
          [ :edit, world_key ],
          variant: :ghost,
          size: :xs,
          icon: "huge/edit-02",
        )
      end
    end
  end

  sig { void }
  def invitations_callout
    Components::Item(variant: :muted, size: :sm, class: "gap-2") do |item|
      item.content do |item_content|
        item_content.title do
          "these friends don't have access (yet) to your world: "
        end
      end
      item.footer(class: "justify-start") do
        @invitable_users
          .partition { |user| pending_invitation_for(recipient: user).nil? }
          .flatten.each do |user|
          if (invitation = pending_invitation_for(recipient: user))
            button_link_to(
              user.name,
              [ :edit, invitation ],
              variant: :ghost,
              icon: "huge/tick-01",
              class: "font-normal border-border",
            )
          else
            button_link_to(
              user.name,
              [ :new, @world, :invitation, recipient_id: user.id ],
              variant: :outline,
              class: "font-normal",
            )
          end
        end
      end
    end
  end
end
