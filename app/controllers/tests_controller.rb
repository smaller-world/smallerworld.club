# typed: true
# frozen_string_literal: true

# Test-only sign-in backdoor for system tests. Mounted only when
# `Rails.env.test?` in `config/routes.rb`; never reachable in development or
# production. See `docs/testing.md` for usage.
class TestsController < ApplicationController
  # == Configuration ==

  allow_unauthenticated_access
  skip_verify_authorized
  before_action :ensure_test_env

  # == Actions ==

  # GET /test/sign_in/:user_id
  def sign_in
    respond_to do |format|
      format.html do
        user = User.find(params.fetch(:user_id))
        verification_request = PhoneNumberVerificationRequest.create_test_mock_for!(user, verified: true)
        start_new_session_for(user, phone_number_verification_request: verification_request)
        redirect_to(worlds_path)
      end
    end
  end

  # GET, POST /test/notification_fixture
  sig { void }
  def notification_fixture
    return head(:not_found) unless ENV["NATIVE_TEST_SERVER"] == "1"

    response.headers["X-Smaller-World-Test-Server"] = "1"
    no_store
    if request.get? && !request.headers["X-Native-Push-Fixture"]
      return head(:no_content)
    end

    require Rails.root.join("test/notification_fixture").to_s
    if request.get?
      render json: NotificationFixture.push_device_status(request.headers)
    elsif params[:scenario] == "invitation"
      render json: NotificationFixture.create_invitation
    else
      render json: NotificationFixture.create
    end
  end

  private

  # == Filters ==

  sig { void }
  def ensure_test_env
    raise "Only available in test" unless Rails.env.test?
  end
end
