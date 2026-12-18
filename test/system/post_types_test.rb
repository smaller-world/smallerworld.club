# typed: strict
# frozen_string_literal: true

require "application_system_test_case"

class PostTypesTest < ApplicationSystemTestCase
  test "post type filter gear returns the owner to the selected feed" do
    owner = users(:bob)
    world = worlds(:bobs_world_two)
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
    world = worlds(:bobs_world_two)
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
end
