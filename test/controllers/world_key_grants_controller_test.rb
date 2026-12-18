# typed: true
# frozen_string_literal: true

require "test_helper"

class WorldKeyGrantsControllerTest < ActionDispatch::IntegrationTest
  NATIVE_HEADERS = { "User-Agent" => "Hotwire Native iOS" }.freeze
  NOTIFICATION_PERMISSION_TRIGGER = "[data-action~='notification-permission-bridge:retrieved@document->notification-token-bridge#requestIfNeeded:once']"

  setup do
    @world = worlds(:bobs_world_one)
    @recipient = users(:sue)
    @key_type = @world.key_types.create!(name: "close friends", color: "pink")
    @grant_message = WorldKey.grant_message(key_type_id: @key_type.id)
  end

  # == Tests ==

  test "viewing a key grant with an altered separator shows an invalid link page" do
    get world_key_grant_path(@grant_message.sub("--", "–"))

    assert_response :bad_request
    assert_select "main", text: /\binvalid\b/i
  end

  test "accepting an invalid key grant shows an invalid link page without granting access" do
    sign_in_as(@recipient)

    assert_no_difference [ -> { WorldKey.count }, -> { WorldInvitation.count } ] do
      post accept_world_key_grant_path("invalid"), as: :turbo_stream
    end

    assert_response :bad_request
    assert_equal "text/html", response.media_type
    assert_select "main", text: /\binvalid\b/i
  end

  test "accepting a key grant gives the recipient access to posts shared with its key type" do
    journal_type = @world.post_types.create!(name: "journal entry")
    photo_type = @world.post_types.create!(name: "photo")
    other_type = @world.key_types.create!(name: "new friends", color: "green")
    create_post(world: @world, body: "shared by invitation", visible_to_key_type_ids: [ @key_type.id ])
    create_post(world: @world, type_name: "photo", body: "outside the invitation", visible_to_key_type_ids: [ other_type.id ])
    sign_in_as(@recipient)

    get world_key_grant_path(@grant_message)
    assert_select "fieldset label", text: /journal entry/
    assert_select "fieldset label", text: /photo/, count: 0

    assert_difference -> { @recipient.world_keys.count }, 1 do
      post accept_world_key_grant_path(@grant_message),
        params: { world_key: { subscribed_post_type_ids: [ "", journal_type.id ] } },
        as: :turbo_stream
    end
    assert_redirected_to world_path(@world)
    key = @recipient.world_keys.find_by!(world: @world)
    assert_equal [ journal_type.id, photo_type.id ].sort, key.subscribed_post_type_ids.sort

    get world_posts_path(@world), headers: { "Turbo-Frame" => "posts" }
    assert_response :success
    assert_includes response.body, "shared by invitation"
    assert_not_includes response.body, "outside the invitation"
  end

  test "accepting a key grant with an empty subscription array mutes only visible post types" do
    @world.post_types.create!(name: "journal entry")
    photo = @world.post_types.create!(name: "photo")
    create_post(world: @world, visible_to_key_type_ids: [ @key_type.id ])
    sign_in_as(@recipient)

    post accept_world_key_grant_path(@grant_message),
      params: { world_key: { subscribed_post_type_ids: [] } },
      headers: { "Accept" => Mime[:turbo_stream].to_s },
      as: :json

    assert_redirected_to world_path(@world), status: :see_other
    assert_equal [ photo.id ], @recipient.world_keys.find_by!(world: @world).subscribed_post_type_ids
  end

  test "accepting with a subscription on iOS requests notification permission on the first world visit" do
    post_type = @world.post_types.create!(name: "journal entry")
    create_post(world: @world, visible_to_key_type_ids: [ @key_type.id ])
    sign_in_as(@recipient, device: devices(:sues_phone))

    post accept_world_key_grant_path(@grant_message),
      params: { world_key: { subscribed_post_type_ids: [ "", post_type.id ] } },
      headers: NATIVE_HEADERS,
      as: :turbo_stream

    assert_redirected_to world_path(@world), status: :see_other
    follow_redirect!(headers: NATIVE_HEADERS.dup)
    assert_response :success
    assert_select NOTIFICATION_PERMISSION_TRIGGER, count: 1

    get world_path(@world), headers: NATIVE_HEADERS
    assert_response :success
    assert_select NOTIFICATION_PERMISSION_TRIGGER, count: 0
  end

  test "accepting with only the hidden subscription value on iOS skips the notification prompt" do
    @world.post_types.create!(name: "journal entry")
    create_post(world: @world, visible_to_key_type_ids: [ @key_type.id ])
    sign_in_as(@recipient, device: devices(:sues_phone))

    assert_difference -> { @recipient.world_keys.count }, 1 do
      post accept_world_key_grant_path(@grant_message),
        params: { world_key: { subscribed_post_type_ids: [ "" ] } },
        headers: NATIVE_HEADERS,
        as: :turbo_stream
    end

    assert_redirected_to world_path(@world), status: :see_other
    follow_redirect!(headers: NATIVE_HEADERS.dup)
    assert_response :success
    assert_select NOTIFICATION_PERMISSION_TRIGGER, count: 0
  end

  test "accepting with another world's post type on iOS skips the notification prompt" do
    @world.post_types.create!(name: "journal entry")
    other_type = worlds(:bobs_world_two).post_types.create!(name: "photo")
    sign_in_as(@recipient, device: devices(:sues_phone))

    assert_difference -> { @recipient.world_keys.count }, 1 do
      post accept_world_key_grant_path(@grant_message),
        params: { world_key: { subscribed_post_type_ids: [ other_type.id ] } },
        headers: NATIVE_HEADERS,
        as: :turbo_stream
    end

    assert_redirected_to world_path(@world), status: :see_other
    follow_redirect!(headers: NATIVE_HEADERS.dup)
    assert_response :success
    assert_select NOTIFICATION_PERMISSION_TRIGGER, count: 0
  end

  test "accepting with a subscription on the web skips the notification prompt" do
    post_type = @world.post_types.create!(name: "journal entry")
    create_post(world: @world, visible_to_key_type_ids: [ @key_type.id ])
    sign_in_as(@recipient, device: devices(:sues_phone))

    assert_difference -> { @recipient.world_keys.count }, 1 do
      post accept_world_key_grant_path(@grant_message),
        params: { world_key: { subscribed_post_type_ids: [ post_type.id ] } },
        as: :turbo_stream
    end

    assert_redirected_to world_path(@world), status: :see_other
    follow_redirect!
    assert_response :success
    assert_select NOTIFICATION_PERMISSION_TRIGGER, count: 0
  end

  test "native sign-in returns to the original grant without accepting it" do
    grant_url = world_key_grant_url(@grant_message)
    verification = PhoneNumberVerificationRequest.create_test_mock_for!(@recipient, verified: false)

    assert_no_grant_writes do
      get grant_url, headers: NATIVE_HEADERS
      assert_redirected_to new_session_path
      follow_redirect!(headers: NATIVE_HEADERS.dup)
      assert_response :success

      verify_phone(verification, phone_number_owner: { time_zone_name: @recipient.time_zone_name })
      assert_redirected_to grant_url, status: :see_other
      follow_redirect!(headers: NATIVE_HEADERS.dup)
      assert_response :success
      assert_select "button", text: "enter #{@world.name}"
    end
  end

  test "native registration returns to the original grant without accepting it" do
    grant_url = world_key_grant_url(@grant_message)
    verification = PhoneNumberVerificationRequest.create!(
      phone_number: "+14165551234",
      ip_address: "127.0.0.1",
      user_agent: NATIVE_HEADERS.fetch("User-Agent"),
    )

    assert_no_grant_writes do
      get grant_url, headers: NATIVE_HEADERS
      assert_redirected_to new_session_path
      follow_redirect!(headers: NATIVE_HEADERS.dup)
      assert_response :success

      verify_phone(verification)
      assert_redirected_to new_account_path
      follow_redirect!(headers: NATIVE_HEADERS.dup)
      assert_response :success
      post account_path, headers: NATIVE_HEADERS, params: {
        user: {
          name: "new friend",
          unconfirmed_email_address: "new-friend@example.com",
          time_zone_name: "America/Toronto",
        },
      }
      assert_redirected_to grant_url, status: :see_other
      follow_redirect!(headers: NATIVE_HEADERS.dup)
      assert_response :success
      assert_select "button", text: "enter #{@world.name}"
    end
  end

  test "a signed-out native friend cannot save an invitation by phone" do
    assert_no_grant_writes do
      post save_world_key_grant_path(@grant_message),
        params: { world_invitation: { recipient_phone_number: @recipient.phone_number } },
        headers: NATIVE_HEADERS,
        as: :turbo_stream
    end

    assert_redirected_to world_key_grant_path(@grant_message), status: :see_other
  end

  test "accepting from a stale signed-in form redirects to the grant after sign-out" do
    sign_in_as(@recipient)
    get world_key_grant_path(@grant_message)
    assert_select "button", text: "enter #{@world.name}"
    delete session_path

    assert_no_grant_writes do
      post accept_world_key_grant_path(@grant_message), as: :turbo_stream
    end

    assert_redirected_to world_key_grant_path(@grant_message), status: :see_other
  end

  test "saving from a stale signed-out form redirects to the grant after sign-in" do
    get world_key_grant_path(@grant_message)
    assert_select "button", text: "save my invitation to my account!"
    sign_in_as(@recipient)

    assert_no_grant_writes do
      post save_world_key_grant_path(@grant_message),
        params: { world_invitation: { recipient_phone_number: @recipient.phone_number } },
        as: :turbo_stream
    end

    assert_redirected_to world_key_grant_path(@grant_message), status: :see_other
  end

  test "saving an invalid grant shows the invalid link page without writing" do
    assert_no_grant_writes do
      post save_world_key_grant_path("invalid"),
        params: { world_invitation: { recipient_phone_number: @recipient.phone_number } },
        as: :turbo_stream
    end

    assert_response :bad_request
    assert_equal "text/html", response.media_type
    assert_select "main", text: /\binvalid\b/i
  end

  test "a web friend can correct the phone number after a failed save" do
    save_path = save_world_key_grant_path(@grant_message)
    @world.invitations.create!(recipient_phone_number: @recipient.phone_number, key_type: @key_type)
    @recipient.world_keys.create!(world: @world, type: @key_type)

    assert_no_grant_writes do
      post save_path,
        params: { world_invitation: { recipient_phone_number: @recipient.phone_number } },
        as: :turbo_stream
    end
    assert_response :unprocessable_content
    assert_select 'turbo-stream[action="replace"][target="save_world_key_grant_form"]' do
      assert_select "form[action=?][method=post]", save_path do
        assert_select "input#world_invitation_recipient_phone_number:not([disabled])"
        assert_select "[role=alert]", text: /already joined/
        assert_select "button", text: "save my invitation to my account!"
      end
    end

    corrected_phone_number = users(:jane).phone_number
    post save_path,
      params: { world_invitation: { recipient_phone_number: corrected_phone_number } },
      as: :turbo_stream
    assert_response :success
    assert @world.invitations.exists?(recipient_phone_number: corrected_phone_number, key_type: @key_type)
  end

  test "saving again in another phone format updates the invitation to the verified type" do
    post save_world_key_grant_path(@grant_message),
      params: { world_invitation: { recipient_phone_number: @recipient.phone_number } },
      as: :turbo_stream
    assert_response :success
    invitation = @world.invitations.find_by!(recipient_phone_number: @recipient.phone_number)

    other_type = @world.key_types.create!(name: "neighbors", color: "green")
    other_message = WorldKey.grant_message(key_type_id: other_type.id)
    assert_no_difference -> { @world.invitations.count } do
      post save_world_key_grant_path(other_message),
        params: { world_invitation: { recipient_phone_number: Phonelib.parse(@recipient.phone_number).international } },
        as: :turbo_stream
    end
    assert_response :success
    assert_equal other_type, invitation.reload.key_type
  end

  test "a direct invitation gives its recipient the invited type and links to their key" do
    selected_type = @world.post_types.create!(name: "journal entry")
    @world.post_types.create!(name: "photo")
    create_post(world: @world, visible_to_key_type_ids: [ @key_type.id ])
    create_post(world: @world, type_name: "photo", visible_to_key_type_ids: [ @key_type.id ])
    invitation = @world.invitations.create!(recipient: @recipient, key_type: @key_type)
    sign_in_as(@recipient)

    get world_invitation_path(invitation)
    assert_redirected_to world_key_grant_path(@grant_message)
    follow_redirect!
    assert_select "button", text: "enter #{@world.name}"
    post accept_world_key_grant_path(@grant_message),
      params: { world_key: { subscribed_post_type_ids: [ "", selected_type.id ] } },
      as: :turbo_stream

    assert_redirected_to world_path(@world), status: :see_other
    key = @recipient.world_keys.find_by!(world: @world)
    assert_equal @key_type, key.type
    assert_equal invitation, key.invitation
    assert_equal [ selected_type.id ], key.subscribed_post_type_ids
  end

  test "opening a grant when the friend already has a key redirects to the world" do
    @recipient.world_keys.create!(world: @world, type: @key_type)
    sign_in_as(@recipient)

    get world_key_grant_path(@grant_message)

    assert_redirected_to world_path(@world)
  end

  test "accepting from a stale form after getting a key shows an alert and preserves the key" do
    sign_in_as(@recipient)
    get world_key_grant_path(@grant_message)
    assert_select "button", text: "enter #{@world.name}"
    existing_key = @recipient.world_keys.create!(world: @world, type: @key_type)

    assert_no_grant_writes do
      post accept_world_key_grant_path(@grant_message),
        params: { world_key: { subscribed_post_type_ids: [ "" ] } },
        as: :turbo_stream
    end

    assert_response :unprocessable_content
    assert_select 'turbo-stream[action="update"][target="flashes"]', text: /failed to create world key/
    assert_equal existing_key, @recipient.world_keys.find_by!(world: @world)
  end

  private

  sig { params(content: T.proc.void).void }
  def assert_no_grant_writes(&content)
    assert_no_difference([ -> { WorldKey.count }, -> { WorldInvitation.count } ], &content)
  end

  sig do
    params(
      verification: PhoneNumberVerificationRequest,
      phone_number_owner: T::Hash[Symbol, String],
    ).void
  end
  def verify_phone(verification, phone_number_owner: {})
    post verify_phone_number_verification_request_path(verification),
      params: {
        phone_number_verification_request: {
          verification_code: verification.verification_code,
          phone_number_owner:,
        },
      },
      headers: NATIVE_HEADERS,
      as: :turbo_stream
  end
end
