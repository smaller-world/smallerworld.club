# typed: strict
# frozen_string_literal: true

require "application_system_test_case"

class PostComposerTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test "new post updates notification eligibility and preview when defaults or post type change" do
    owner = users(:bob)
    eligible_friend = users(:sue)
    muted_friend = users(:jane)
    world = worlds(:bobs_world_two)
    key_type = create_member_key(world:, recipient: eligible_friend).type!
    post_type = post_types(:bobs_second_journal_entry)
    poem = world.post_types.find_by!(name: "poem")
    world.keys.find_by!(recipient: eligible_friend).update!(muted_post_type_ids: [ poem.id ])
    world.keys.create!(recipient: muted_friend, type: key_type, muted_post_type_ids: [ post_type.id ])
    sign_in_as(owner)
    visit world_path(world)
    click_button "new post"
    click_link post_type.name
    find("label", exact_text: "on by default").click
    find("label", exact_text: key_type.name).click

    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "label", text: /\Ashared with\s+#{key_type.name}\z/
      assert_selector "button[aria-label='shared with #{eligible_friend.name} without a notification'][aria-pressed='true']"
      assert_selector "button[aria-label='shared with #{muted_friend.name} without a notification'][aria-pressed='true']"

      find("label", exact_text: "no notifications by default").click
      assert_selector "button[aria-label='shared with #{eligible_friend.name} with a notification'][aria-pressed='true']"
      assert_selector "button[aria-label='shared with #{muted_friend.name} without a notification'][aria-pressed='true']"
      assert_selector "button[aria-label='shared with #{muted_friend.name} with a notification']:disabled"
      click_button "close"
    end

    assert_selector "p", exact_text: "#{eligible_friend.name} will receive notifications"
    click_button post_type.name
    find("el-option", exact_text: poem.name).click
    assert_selector "p", exact_text: "no notifications will be sent"

    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "button[aria-label='shared with #{eligible_friend.name} without a notification'][aria-pressed='true']"
      click_button "close"
    end
  end

  test "new post keeps key types and individual exceptions in sync with advanced settings" do
    owner = users(:bob)
    excluded_friend = users(:sue)
    same_type_friend = users(:jane)
    other_friend = User.create!(
      name: "Alex",
      email_address: "alex@example.com",
      phone_number: "+14165550177",
      time_zone_name: "America/Toronto",
    )
    world = worlds(:bobs_world_two)
    key_type = create_member_key(world:, recipient: excluded_friend).type!
    create_member_key(world:, recipient: same_type_friend)
    other_type = world_key_types(:bobs_chosen_family)
    world.keys.create!(recipient: other_friend, type: other_type)

    sign_in_as(owner)
    visit world_path(world)
    click_button "new post"
    click_link "journal entry"
    find("label", exact_text: key_type.name).click

    click_button "advanced settings"
    within("dialog[open]") do
      find("button[aria-label='hidden from #{excluded_friend.name}']").click
      find("button[aria-label='shared with #{other_friend.name} without a notification']").click
      click_button "close"
    end
    assert_no_selector "dialog[open]", visible: :all

    assert_selector "label", exact_text: "on by default"
    within(find("[data-slot='field-set']", text: "but not with...")) do
      find("label", exact_text: excluded_friend.name).assert_selector("[role='checkbox'][aria-checked='true']")
    end
    within(find("[data-slot='field-set']", text: "and also...")) do
      find("label", exact_text: other_friend.name).assert_selector("[role='checkbox'][aria-checked='true']")
    end

    click_button "advanced settings"
    within("dialog[open]") do
      find("label", text: /\Ashared with\s+#{key_type.name}\z/).click
      assert_selector "button[aria-label='hidden from #{same_type_friend.name}'][aria-pressed='true']"
      click_button "close"
    end

    find("label", exact_text: key_type.name).assert_selector("[role='checkbox'][aria-checked='false']")
    assert_no_text "but not with..."
    within(find("[data-slot='field-set']", text: "and also...")) do
      find("label", exact_text: other_friend.name).assert_selector("[role='checkbox'][aria-checked='true']")
    end
  end

  test "publishing applies both individual sharing exceptions from advanced settings" do
    owner = users(:bob)
    hidden_friend = users(:sue)
    included_friend = users(:jane)
    world = worlds(:bobs_world_two)
    selected_type = create_member_key(world:, recipient: hidden_friend).type!
    unselected_type = world.key_types.create!(name: "close friends", color: "pink")
    world.keys.create!(recipient: included_friend, type: unselected_type)
    earlier_body = "a post both friends can see"
    create_post(
      world:,
      body: earlier_body,
      visible_to_key_type_ids: [ selected_type.id, unselected_type.id ],
      notify_by_default: false,
    )

    sign_in_as(owner)
    visit world_path(world)
    click_button "new post"
    click_link "journal entry"
    body = "a post shared by individual choice"
    editor = find("lexxy-editor [contenteditable='true']")
    editor.click
    editor.set(body)
    assert_text(/draft saved at /)
    find("label", exact_text: selected_type.name).click
    click_button "advanced settings"
    within("dialog[open]") do
      find("button[aria-label='hidden from #{hidden_friend.name}']").click
      find("button[aria-label='shared with #{included_friend.name} without a notification']").click
      click_button "close"
    end
    click_button "submit post"
    assert_current_path world_path(world), ignore_query: true
    assert_text body

    sign_in_as(hidden_friend)
    visit world_path(world)
    assert_text earlier_body
    assert_no_text body

    sign_in_as(included_friend)
    visit world_path(world)
    assert_text earlier_body
    assert_text body
  end

  test "owner resumes a draft and publishes with its sharing and notification choices" do
    owner = users(:bob)
    world = worlds(:bobs_world_two)
    friend = users(:sue)
    included_friend = users(:jane)
    create_member_key(world:, recipient: friend)
    other_type = world.key_types.create!(name: "close friends", color: "pink")
    world.keys.create!(recipient: included_friend, type: other_type)
    share_friend = "button[aria-label='shared with #{friend.name} without a notification']"
    notify_included_friend = "button[aria-label='shared with #{included_friend.name} with a notification']"

    sign_in_as(owner)

    visit world_path(world)
    click_button "new post"
    click_link "journal entry"

    clock = page.driver.with_playwright_page(&:clock)
    time = Time.current
    clock.set_fixed_time(time.iso8601)
    saved_text = /\Adraft saved at /

    fill_in "post[title]", with: "a draft title"
    find("input[name='post[emoji]']").click
    title_save = find("p", text: saved_text, wait: 10).text

    clock.set_fixed_time((time + 1.minute).iso8601)
    within("em-emoji-picker") do
      first('button[aria-label="😀"]', wait: 10).click
    end
    assert_field "post[emoji]", with: "😀"
    emoji_save = find("p", text: saved_text, wait: 10) { |label| label.text != title_save }.text

    body = "a draft body"
    editor = find("lexxy-editor [contenteditable='true']")
    editor.click
    clock.set_fixed_time((time + 2.minutes).iso8601)
    editor.set(body)
    body_save = find("p", text: saved_text, wait: 10) { |label| label.text != emoji_save }.text

    clock.set_fixed_time((time + 3.minutes).iso8601)
    find("label", text: "new friends").click
    type_save = find("p", text: saved_text, wait: 10) { |label| label.text != body_save }.text

    clock.set_fixed_time((time + 4.minutes).iso8601)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "button[aria-label='shared with #{friend.name} with a notification'][aria-pressed='true']"
      find(share_friend).click
      find(notify_included_friend).click
      click_button "close"
    end
    assert_selector("p", text: saved_text, wait: 10) { |label| label.text != type_save }

    visit world_path(world)
    click_button "new post"
    click_button "continue from draft?"

    within("form[action='#{world_posts_path(world)}']", wait: 10) do
      assert_field "post[title]", with: "a draft title"
      assert_field "post[emoji]", with: "😀"
      assert_selector "lexxy-editor[name='post[body]'] [contenteditable='true']",
        text: body
      find("label", text: "new friends").assert_selector('[role="checkbox"][aria-checked="true"]')
      click_button "advanced settings"
      within("dialog[open]") do
        assert_selector "#{share_friend}[aria-pressed='true']"
        assert_selector "#{notify_included_friend}[aria-pressed='true']"
        click_button "close"
      end
      assert_enqueued_jobs 1, only: DeliverNotificationJob do
        click_button "submit post"
        assert_current_path world_path(world), ignore_query: true
      end
    end

    assert_text "a draft title"
    assert_text body
    assert_text "😀"
    post = world.posts.select { |published_post| published_post.title == "a draft title" }.sole
    notification = post.notifications.find_by!(recipient: included_friend)
    assert_enqueued_with(job: DeliverNotificationJob, args: [ notification ])

    sign_in_as(friend)
    visit world_path(world)
    assert_text body

    sign_in_as(included_friend)
    visit world_path(world)
    assert_text body
  end

  test "resuming a draft preserves an explicitly silent audience with notifications on by default" do
    owner = users(:bob)
    friend = users(:sue)
    world = worlds(:bobs_world_two)
    key_type = create_member_key(world:, recipient: friend).type!
    body = "a quiet update"

    sign_in_as(owner)
    visit world_path(world)
    click_button "new post"
    click_link "journal entry"
    clock = page.driver.with_playwright_page(&:clock)
    time = Time.current
    clock.set_fixed_time(time.iso8601)
    editor = find("lexxy-editor [contenteditable='true']")
    editor.click
    editor.set(body)
    saved_text = /draft saved at /
    previous_save = find("p", text: saved_text).text
    clock.set_fixed_time((time + 1.minute).iso8601)
    find("label", exact_text: key_type.name).click
    type_save = find("p", text: saved_text) { |label| label.text != previous_save }.text
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "button[aria-label='shared with #{friend.name} with a notification'][aria-pressed='true']"
      clock.set_fixed_time((time + 2.minutes).iso8601)
      find("button[aria-label='shared with #{friend.name} without a notification']").click
      click_button "close"
    end
    assert_selector("p", text: saved_text) { |label| label.text != type_save }

    visit world_path(world)
    click_button "new post"
    click_button "continue from draft?"
    within("form[action='#{world_posts_path(world)}']") do
      assert_text body
      assert_no_enqueued_jobs only: DeliverNotificationJob do
        click_button "submit post"
        assert_current_path world_path(world), ignore_query: true
      end
    end

    sign_in_as(friend)
    visit world_path(world)
    assert_text body
  end

  test "editing previews and queues only the newly selected notification" do
    owner = users(:bob)
    queued_friend = users(:sue)
    new_friend = users(:jane)
    world = worlds(:bobs_world_two)
    type = create_member_key(world:, recipient: queued_friend).type!
    create_member_key(world:, recipient: new_friend)
    post = create_post(world:, visible_to_key_type_ids: [ type.id ], user_ids_to_notify: [ queued_friend.id ])
    queued_notification = post.notifications.find_by!(recipient: queued_friend)
    assert_enqueued_with(job: DeliverNotificationJob, args: [ queued_notification ])

    sign_in_as(owner)
    visit edit_post_path(post)
    assert_text "no new notifications will be sent"
    click_button "advanced settings"
    within("dialog[open]") do
      find("button[aria-label='shared with #{new_friend.name} with a notification']").click
      click_button "close"
    end
    assert_selector "p", exact_text: "#{new_friend.name} will be notified when you save"

    assert_enqueued_jobs 1, only: DeliverNotificationJob do
      click_button "save changes"
      assert_current_path world_path(world), ignore_query: true
    end
    new_notification = post.notifications.find_by!(recipient: new_friend)
    assert_enqueued_with(job: DeliverNotificationJob, args: [ new_notification ])

    visit edit_post_path(post)
    assert_text "no new notifications will be sent"
    assert_no_enqueued_jobs(only: DeliverNotificationJob) do
      click_button "save changes"
      assert_current_path world_path(world), ignore_query: true
    end
  end

  test "editing shows a muted friend as shared and removes the stale notification selection on save" do
    owner = users(:bob)
    friend = users(:sue)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ friend.id ])
    notify_button = "button[aria-label='shared with #{friend.name} with a notification']"
    share_button = "button[aria-label='shared with #{friend.name} without a notification']"

    sign_in_as(owner)
    visit edit_post_path(post)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "#{notify_button}[aria-pressed='true']:enabled"
    end

    key.update!(muted_post_type_ids: [ post.type_id ])
    visit edit_post_path(post)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "#{share_button}[aria-pressed='true']:enabled"
      assert_selector "#{notify_button}[aria-pressed='false']:disabled"
      click_button "close"
    end
    click_button "save changes"
    assert_current_path world_path(world), ignore_query: true
    key.update!(muted_post_type_ids: [])
    visit edit_post_path(post)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "#{share_button}[aria-pressed='true']:enabled"
      assert_selector "#{notify_button}[aria-pressed='false']:enabled"
    end
  end

  test "editing shows a notification already sent to a friend who later muted the post type" do
    owner = users(:bob)
    friend = users(:sue)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ friend.id ])
    post.notifications.find_by!(recipient: friend).update!(delivered_at: Time.current)
    key.update!(muted_post_type_ids: [ post.type_id ])

    sign_in_as(owner)
    visit edit_post_path(post)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector "button[aria-label='notification sent to #{friend.name}'][aria-pressed='true']:enabled"
    end
  end

  test "editing notification defaults changes queued selections and preserves sent notifications" do
    owner = users(:bob)
    delivered_friend = users(:sue)
    queued_friend = users(:jane)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: delivered_friend)
    create_member_key(world:, recipient: queued_friend)
    post = create_post(
      world:,
      visible_to_key_type_ids: [ key.type_id ],
      user_ids_to_notify: [ delivered_friend.id, queued_friend.id ],
    )
    post.notifications.find_by!(recipient: delivered_friend).update!(delivered_at: Time.current)
    delivered_button = "button[aria-label='notification sent to #{delivered_friend.name}'][aria-pressed='true']:enabled"
    delivered_share_button = "button[aria-label='shared with #{delivered_friend.name} without a notification']:disabled"
    queued_notify_button = "button[aria-label='shared with #{queued_friend.name} with a notification'][aria-pressed='true']"
    queued_share_button = "button[aria-label='shared with #{queued_friend.name} without a notification'][aria-pressed='true']"

    sign_in_as(owner)
    visit edit_post_path(post)
    click_button "advanced settings"
    within("dialog[open]") do
      assert_selector delivered_button
      assert_selector delivered_share_button
      assert_selector queued_notify_button

      find("label", exact_text: "send notifications by default").click
      assert_selector delivered_button
      assert_selector delivered_share_button
      assert_selector queued_share_button

      find("label", exact_text: "no notifications by default").click
      assert_selector delivered_button
      assert_selector delivered_share_button
      assert_selector queued_notify_button
    end
  end
end
