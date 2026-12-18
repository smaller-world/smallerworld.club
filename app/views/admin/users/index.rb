# typed: strict
# frozen_string_literal: true

class Views::Admin::Users::Index < Views::Base
  include Phlex::Rails::Helpers::ImageTag

  # == Initialization ==

  sig { params(users: T::Enumerable[User]).void }
  def initialize(users:)
    super()
    @users = users
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(
      page_title: "development users",
      disable_cache: true,
      container_size: :"2xl",
    ) do |app_layout|
      app_layout.with_navigation do |navigation_bar|
        navigation_bar.button_back_to("admin dashboard", [ :admin, :dashboard ])
      end

      app_layout.page_container(class: "flex flex-col gap-6") do
        div do
          h1(class: "text-2xl") { "development users" }
          p(class: "text-sm text-muted-foreground") { "all local accounts. switching replaces this browser's current session." }
        end

        Components::ItemGroup(class: "gap-3") do |item_group|
          @users.each do |user|
            item_group.item(variant: :outline) do |item|
              item.content do |content|
                content.title { user.name }
                content.description { user.phone_number }
              end
              item.actions do
                Components::Form(
                  user,
                  action: switch_admin_user_path(user),
                  method: :post,
                  data: { turbo: false },
                ) do |form|
                  form.submit(variant: :secondary, aria: { label: "switch to #{user.name}" }) do
                    "switch to this account"
                  end
                end
              end
            end
          end
        end

        section(class: "flex flex-col gap-3") do
          h2(class: "text-xl") { "seed baseline" }
          p(class: "text-sm text-muted-foreground") do
            "these scenarios show how accounts start. local changes can leave them out of date. " \
              "the graph also shows rowan's local post visibility setup."
          end
          div(class: "overflow-x-auto") do
            image_tag(
              "development-seed-graph.svg",
              alt: "seed baseline with directed keys and pending invitations. rowan's local world has " \
                "alex and blair in chosen family, casey and drew in new friends, and ellis and frankie in acquaintances.",
              class: "min-w-xl",
            )
          end
          p(class: "text-sm text-muted-foreground") do
            "arrows point from worlds to key recipients. dashed arrows are pending invitations " \
              "for new friends. repeated names are the same account. post counts include intros."
          end
          dl(class: "text-sm flex flex-col gap-3") do
            scenario(
              "alex",
              "owns a world with only its intro and no friends. can see blair's historical journal " \
                "entries and posts shared with new friends in casey's world.",
            )
            scenario(
              "blair",
              "migrated · review pending. all four friends start with “existing friends” keys. " \
                "the key types review opens when blair enters his world and repeats until he saves. " \
                "each of the 60 historical posts keeps its audience by person. " \
                "a favorited journal entry is hidden from drew and has a reaction from casey.",
            )
            scenario(
              "casey",
              "owns a world with 8 posts, shared with alex and blair, and a quiet corner with " \
                "only its intro and no friends. the field note is shared with chosen family, " \
                "which includes blair. ellis has a pending new friends invitation.",
            )
            scenario(
              "drew",
              "owns a world with 3 posts, shared with casey. has a pending invitation to blair. " \
                "reacts to ellis's favorited post.",
            )
            scenario(
              "ellis",
              "owns a world with 15 posts. a favorited post is shared with chosen family (blair) " \
                "and drew by name. the newest post is visible only to ellis.",
            )
            scenario(
              "read state and notifications",
              "keys held by blair were visited now; other keys were visited a week ago. posts " \
                "span recent days. four delivered notification examples cover a post, reaction, " \
                "accepted key, and pending invitation; only the reaction is marked received.",
            )
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { params(name: String, description: String).void }
  def scenario(name, description)
    div do
      dt(class: "font-heading font-semibold") { name }
      dd(class: "text-muted-foreground") { description }
    end
  end
end
