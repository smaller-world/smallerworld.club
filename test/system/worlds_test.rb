# typed: strict
# frozen_string_literal: true

require "application_system_test_case"

class WorldsTest < ApplicationSystemTestCase
  test "a user creates their first world from the worlds page" do
    user = users(:jane)
    user.update!(email_address: "jane@example.com")
    world_name = "Jane's World"

    sign_in_as(user)
    assert_current_path worlds_path
    click_link "create your world"

    fill_in "world[name]", with: world_name
    attach_file "world_icon", file_fixture("ellis.png"), make_visible: true
    click_button "crop and continue"
    find("input[name='world[icon]']", visible: false, wait: 10) { |input| input.value.present? }
    find(:button, text: /\Acreate /).click

    assert_selector "h1", text: world_name
    visit worlds_path
    assert_link world_name
    assert_no_link "create your world"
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
