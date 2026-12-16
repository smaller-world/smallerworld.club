# typed: true
# frozen_string_literal: true

class DevicePushTokensController < ApplicationController
  # == Configuration ==

  allow_unauthenticated_access
  skip_verify_authorized

  # == Actions ==

  # POST /device/push_tokens/test
  def test
    respond_to do |format|
      format.turbo_stream do
        current_device = Current.device!
        world = if (world_id = params[:world_id])
          world = World.find(world_id)
          world if allowed_to?(:show?, world)
        end
        begin
          current_device.send_test_notification(world:)
          render turbo_stream: append_toast("test notification sent!", type: :success)
        rescue => error
          render turbo_stream: append_toast(
            "failed to send notification: #{error.message}",
            type: :error,
          )
        end
      end
    end
  end

  # PUT/PATCH /device/push_token
  def update
    respond_to do |format|
      current_device = Current.device!
      device_params = params.expect(device: [ :push_token ])
      if current_device.update(device_params)
        format.turbo_stream do
          actions = T.let([], T::Array[ActiveSupport::SafeBuffer])
          if current_device.push_token_previously_changed?
            actions << append_toast(
              "push notifications enabled <3",
              type: :success,
            )
          end
          render turbo_stream: actions
        end
        format.json do
          render json: { device_id: current_device.id }
        end
      else
        error = current_device.errors.full_messages.first
        Sentry.capture_message([ "Failed to update device push token", error ].compact.join(": "))
        message = [ "failed to update push token", error ].compact.join(": ")
        format.turbo_stream do
          render turbo_stream: append_toast(message, type: :error), status: :unprocessable_content
        end
        format.json do
          render json: { error: message }, status: :unprocessable_content
        end
      end
    end
  end
end
