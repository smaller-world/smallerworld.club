# typed: strict
# frozen_string_literal: true

class Views::WorldKeyTypes::Index < Views::Base
  include Phlex::Rails::Helpers::Pluralize

  # == Initialization ==

  sig { params(world: World, return_url: T.nilable(String)).void }
  def initialize(world:, return_url:)
    super()
    @world = world
    @return_url = return_url
    @key_count_by_type_id = T.let(@world.keys.group(:type_id).count, T::Hash[String, Integer])
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "your key types") do |app_layout|
      app_layout.with_navigation(class: "max-w-md") do |navigation_bar|
        if @return_url
          navigation_bar.button_link_to("back", @return_url, icon: "huge/link-backward")
        else
          navigation_bar.button_back_to("your friends", [ @world, :keys ])
        end
      end

      app_layout.page_container(class: "max-w-md") do
        Components::ItemGroup() do |item_group|
          @world.key_types.alphabetical.each do |key_type|
            key_type_item(key_type)
          end

          item_group.item(class: "flex gap-3") do
            item_group.separator(class: "flex-1 shrink-auto")
            p(class: "text-center text-xs text-muted-foreground") do
              "pick a key to edit, or"
            end
            item_group.separator(class: "flex-1 shrink-auto")
          end

          item_group.item(
            element: :a,
            href: url_for([ :new, @world, :key_type, only_path: true ]),
            variant: :outline,
            size: :sm,
            class: "border-dashed",
            data: { controller: "return-to-self" },
          ) do |item|
            item.media(variant: :icon) do
              Icon("huge/plus-sign-square")
            end
            item.content(class: "gap-0") do |item_content|
              item_content.title do
                "new key type"
              end
            end
          end
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { params(key_type: WorldKeyType).void }
  def key_type_item(key_type)
    num_keys = num_keys_with_type(key_type)
    Components::Item(
      element: :a,
      href: url_for([ :edit, key_type ]),
      variant: :muted,
      size: :sm,
      role: "listitem",
      data: {
        controller: "return-to-self",
        key_color: key_type.color,
      },
    ) do |item|
      item.content do |item_content|
        item_content.title(class: "flex items-center gap-1.5 text-key-foreground") do
          Icon("huge/key-02")
          span { key_type.name }
        end
        if num_keys.positive?
          item_content.description do
            plain(pluralize(num_keys_with_type(key_type), "friend"))
            whitespace
            plain("with this key type")
          end
        end
      end
    end
  end

  sig { params(key_type: WorldKeyType).returns(Integer) }
  def num_keys_with_type(key_type)
    @key_count_by_type_id.fetch(key_type.id, 0)
  end
end
