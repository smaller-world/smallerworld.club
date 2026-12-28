# typed: strict
# frozen_string_literal: true

class Components::AppFooter < Components::Base
  sig { override.void }
  def view_template
    footer(class: "flex items-center justify-center gap-2 pb-10 text-xs") do
      link_to("contact us", new_contact_request_path, class: "link")
      span(aria: { hidden: true }) { "·" }
      link_to("terms and policies", policies_path, class: "link")
    end
  end
end
