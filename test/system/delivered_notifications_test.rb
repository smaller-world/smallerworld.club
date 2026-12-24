# typed: true
# frozen_string_literal: true

require "application_system_test_case"

class DeliveredNotificationsTest < ApplicationSystemTestCase
  test "a signed-in native page removes only revoked alerts on launch and resume and skips empty lists" do
    friend = users(:sue)
    world = worlds(:bobs_world_two)
    key = create_member_key(world:, recipient: friend)
    first, second = Array.new(2) do
      post = create_post(world:, visible_to_key_type_ids: [ key.type_id ], user_ids_to_notify: [ friend.id ])
      post.notifications.find_by!(recipient: friend)
    end
    first.revoke!
    page.driver.with_playwright_page do |browser|
      agent = "#{browser.evaluate('navigator.userAgent')} Hotwire Native iOS bridge-components: [delivered-notifications]"
      session = browser.context.new_cdp_session(browser)
      session.send_message("Network.setUserAgentOverride", params: { userAgent: agent })
      browser.add_init_script(script: <<~JS)
        window.delivered = #{[ first.id.upcase, second.id, "legacy" ].to_json}
        window.removed = []
        window.submissions = []
        document.addEventListener("submit", ({ target }) => {
          if (target.action.includes("/account/notifications/reconcile")) window.submissions.push(target.action)
        }, true)
        document.addEventListener("web-bridge:ready", () => {
          const bridge = window.HotwireNative.web
          bridge.setAdapter({
            platform: "ios",
            supportedComponents: ["delivered-notifications"],
            supportsComponent(name) { return this.supportedComponents.includes(name) },
            receive(message) {
              if (message.event === "list") {
                queueMicrotask(() => bridge.receive({ ...message, data: { identifiers: window.delivered } }))
              } else if (message.event === "remove") {
                window.removed.push(message.data.identifiers)
              }
            }
          })
        })
      JS
      sign_in_as(friend)
      browser.wait_for_function("() => window.removed.length > 0", timeout: 3000)
      assert_equal [ [ first.id.upcase ] ], browser.evaluate("window.removed")

      second.revoke!
      browser.evaluate("window.delivered.shift()")
      resume(browser)
      browser.wait_for_function("() => window.removed.length > 1", timeout: 3000)
      assert_equal [ [ first.id.upcase ], [ second.id ] ], browser.evaluate("window.removed")

      browser.evaluate("window.delivered = []")
      resume(browser)
      assert_equal 2, browser.evaluate("window.submissions.length")
    end
  end

  private

  def resume(browser)
    browser.evaluate('document.dispatchEvent(new Event("visibilitychange", { bubbles: true }))')
  end
end
