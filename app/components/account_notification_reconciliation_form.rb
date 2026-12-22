# typed: strict
# frozen_string_literal: true

class Components::AccountNotificationReconciliationForm < Components::Base
  include Phlex::Rails::Helpers::FormWith

  sig { override.void }
  def view_template
    form_with(
      url: account_notifications_reconcile_path,
      data: {
        turbo: false,
        controller: "async-submission delivered-notifications-bridge",
        async_submission_accept: "application/json",
        delivered_notifications_bridge_limit_value: AccountNotificationsController::MAX_IDS,
        action: token_list(
          "page-visibility:visible@document->delivered-notifications-bridge#list",
          "async-submission:success->delivered-notifications-bridge#remove",
        ),
      },
      html: { hidden: true },
    ) do
      # The bridge adds identifiers to FormData at submission time.
    end
  end
end
