# typed: strict
# frozen_string_literal: true

require "application_system_test_case"

class WorldsTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test "post type filter gear returns the owner to the selected feed" do
    owner = users(:bob)
    world = create_world(owner:)
    journal = create_post(world:, body: "a journal post")
    create_post(world:, type_name: "poem", body: "a poem post")
    filtered_path = world_path(world, post_type_id: journal.type_id)
    edit_path = edit_post_type_path(journal.type_id)

    sign_in_as(owner)
    visit world_path(world)
    find("label", text: "journal entry").click
    assert_current_path filtered_path

    find_link(href: /#{Regexp.escape(edit_path)}(?:\?|\z)/).click
    assert_current_path edit_path, ignore_query: true
    click_link "back", exact: true
    assert_current_path filtered_path
    within("label", text: "journal entry") do
      assert_selector '[role="radio"][aria-checked="true"]'
    end
    assert_text "a journal post"
    assert_no_text "a poem post"

    find_link(href: /#{Regexp.escape(edit_path)}(?:\?|\z)/).click
    fill_in "post_type[name]", with: "daily journal"
    click_button "save changes"
    assert_current_path filtered_path
    within("label", text: "daily journal") do
      assert_selector '[role="radio"][aria-checked="true"]'
    end
    assert_text "a journal post"
    assert_no_text "a poem post"
  end

  test "editing and creating post types return the owner to the open picker" do
    owner = users(:bob)
    world = create_world(owner:)
    journal = create_post(world:)
    poem = world.post_types.find_by!(name: "poem")
    filtered_path = world_path(world, post_type_id: journal.type_id)
    picker_path = "#{filtered_path}&new_post=1"
    edit_path = edit_post_type_path(poem)

    sign_in_as(owner)
    visit filtered_path
    click_button "new post"
    within("dialog[open]") do
      find_link(href: /#{Regexp.escape(edit_path)}(?:\?|\z)/).click
    end

    fill_in "post_type[name]", with: "short poem"
    click_button "save changes"
    assert_current_path picker_path
    within("dialog[open]") do
      assert_link "short poem"
      click_link "something else!"
    end

    fill_in "post_type[name]", with: "journal entry"
    click_button "create post type"
    assert_text "already exists"
    fill_in "post_type[name]", with: "field notes"
    click_button "create post type"

    assert_current_path picker_path
    within("dialog[open]") do
      assert_link "field notes"
    end
  end

  test "a user creates their first world from the worlds page" do
    user = users(:jane)
    user.update!(email_address: "jane@example.com")
    world_name = "Jane's World"

    sign_in_as(user)
    assert_current_path worlds_path
    click_link "create your world"

    fill_in "world[name]", with: world_name
    attach_file "world_icon", file_fixture("world_icon.png"), make_visible: true
    click_button "crop and continue"
    find("input[name='world[icon]']", visible: false, wait: 10) { |input| input.value.present? }
    find(:button, text: /\Acreate /).click

    assert_selector "h1", text: world_name
    visit worlds_path
    assert_link world_name
    assert_no_link "create your world"
  end

  test "owner resumes a draft and publishes with its sharing and notification choices" do
    owner = users(:bob)
    world = create_world(owner:, name: "Draft World")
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

  test "scrolling the feed loads more posts via turbo stream" do
    owner = users(:bob)
    world = create_world(owner:, name: "Scroll World")
    first_created_at = 1.hour.ago
    7.times do |i|
      create_post(world:, body: "post number #{i}", created_at: first_created_at + i.minutes)
    end

    sign_in_as(owner)
    current_window.resize_to(1024, 600)

    visit world_path(world)
    assert_text "post number 6"
    assert_no_text "post number 0", wait: 0

    page.execute_script("window.scrollTo(0, document.body.scrollHeight)")
    assert_text "post number 0", wait: 10
    assert_text "post number 6"
  end
end
