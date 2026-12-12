# typed: true
# frozen_string_literal: true

class WellKnownController < PublicController
  # == Actions ==

  # GET /.well-known/apple-app-site-association
  def apple_app_site_association
    respond_to do |format|
      format.any(:html, :json) do
        send_file(
          Rails.root.join("config/apple-app-site-association.json"),
          type: "application/json",
          disposition: "inline",
        )
      end
    end
  end
end
