# typed: true
# frozen_string_literal: true

class ApplicationController < ActionController::Base
  extend T::Sig
  extend T::Helpers

  # == Libraries ==

  include Pagy::Method

  # == Modules ==

  include Authentication
  include BooleanParams
  include ClientDetection
  include DeviceIdentification
  include SentryIdentification
  include TaggedLogging
  include ToastStreaming
  include LogActions
  include FlashActions
  include WorldKeyTypesReviewGate

  # == Configuration ==

  layout false

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # == Filters ==

  rescue_from ActionPolicy::Unauthorized, with: :handle_unauthorized

  # == Action Policy ==

  verify_authorized
  authorize :user, through: -> { Current.user }
  authorize :device, through: -> { Current.device }

  # == Prosopite ==

  unless Rails.env.production?
    around_action :n_plus_one_detection

    def n_plus_one_detection
      Prosopite.scan
      yield
    ensure
      Prosopite.finish
    end
  end

  private

  # == Callbacks ==

  sig { params(error: ActionPolicy::Unauthorized).void }
  def handle_unauthorized(error)
    case formats.first
    when :turbo_stream
      message = "sorry! you don't have the permission to do that :("
      render turbo_stream: append_toast(message, type: :error), status: :forbidden
    when :html
      render Views::Errors::Forbidden.new, layout: false, status: :forbidden
    else
      head :forbidden
    end
  end
end
