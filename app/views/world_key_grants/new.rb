# typed: strict
# frozen_string_literal: true

class Views::WorldKeyGrants::New < Views::Base
  # == Initialization ==

  sig { params(grant: WorldKeyGrant, return_url: T.nilable(String)).void }
  def initialize(grant:, return_url: nil)
    super()
    @grant = grant
    @return_url = return_url

    @world = T.let(grant.world, World)
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(
      container_size: :md,
      page_title: "add a friend to your world",
      disable_cache: true,
    ) do |app_layout|
      app_layout.with_navigation do |navigation_bar|
        if @return_url
          navigation_bar.button_link_to("back", @return_url, icon: "huge/link-backward")
        else
          navigation_bar.button_back_to("your friends", [ @world, :keys ])
        end
      end

      app_layout.page_container do
        turbo_frame_tag("world_key_grant_form", target: "_top") do
          Components::WorldKeyGrantForm(grant: @grant)
        end
      end
    end
  end
end
