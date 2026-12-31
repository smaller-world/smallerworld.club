# typed: true
# frozen_string_literal: true

class AccountNotificationsController < ApplicationController
  MAX_IDS = 100
  UUID = /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/

  skip_verify_authorized

  # POST /account/notifications/reconcile
  def reconcile
    respond_to do |format|
      format.json do
        ids = params[:notification_ids]
        return head :bad_request unless ids.is_a?(Array) && ids.size <= MAX_IDS

        revoked = Current.user!.received_notifications.revoked.where(noticeable_type: "Post", id: ids.grep(UUID))
        render(json: { revoked_notification_ids: revoked.ids })
      end
    end
  end

  private

  def request_authentication
    head :unauthorized
  end
end
