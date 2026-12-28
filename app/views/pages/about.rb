# typed: strict
# frozen_string_literal: true

class Views::Pages::About < Views::Base
  # == Template ==

  sig { override.void }
  def view_template
    Components::AppLayout(page_title: "about", show_footer: true) do |layout|
      layout.page_container(class: "gap-4 text-pretty") do
        h1(class: "text-xl font-semibold text-balance") { "hi! we’re the team behind smaller world." }
        p do
          "we think it should be easier to know how your friends are really doing. " \
            "so we made a little place for you to share what’s on your mind with the people you’re close to."
        end
        p do
          plain("people in Canada are already using smaller world, and we’re expanding to the US. you can find us on the ")
          link_to("App Store", install_path, class: "link")
          plain(".")
        end
        p(class: "text-sm text-muted-foreground text-balance") do
          "smaller world, operated by 1001446365 Ontario Inc., Ontario, Canada"
        end
      end
    end
  end
end
