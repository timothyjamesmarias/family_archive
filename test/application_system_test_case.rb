require "test_helper"
require "capybara/selenium/driver"

# Chrome 158 refuses the "*" origin Capybara 3.40 sends to clear storage when
# it resets a session, so every system test errored in teardown. This clears
# the same things by name: every cookie, and local storage for the app's
# origin, the only one the tests visit. Delete it once a Capybara release
# includes teamcapybara/capybara#2868.
module ChromeResetWithoutWildcardOrigin
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    app_origin = Capybara.current_session.server&.base_url
    return unless app_origin && params[:storageTypes].include?("local_storage")

    super(cmd, origin: app_origin, storageTypes: "local_storage")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  # The first browser interaction in a run waits on Vite serving assets, which
  # exceeds Capybara's 2s default.
  Capybara.default_max_wait_time = 10

  def sign_in_as(email: "member@example.com", password: "password123", admin: false)
    User.create!(email: email, password: password, name: "Test User", admin: admin)

    visit new_user_session_path
    fill_verified "user_email", email
    fill_verified "user_password", password
    page.execute_script("document.getElementById('user_password').form.requestSubmit()")

    assert_no_current_path new_user_session_path
  end

  # Uppy hides its file inputs off-screen, which Capybara refuses to interact
  # with; unhiding them and setting the first directly feeds Uppy the same
  # `change` event a picked file would.
  def attach_to_uppy(path)
    input = find(".uppy-Dashboard input[type='file']", visible: :all, match: :first)
    page.execute_script(<<~JS)
      document.querySelectorAll(".uppy-Dashboard input[type=file]").forEach((el) => {
        el.style.opacity = "1"
        el.style.display = "block"
        el.style.visibility = "visible"
        el.style.width = "1px"
        el.style.height = "1px"
      })
    JS
    input.set(path)
  end

  # Headless Chrome sometimes leaves a freshly loaded page deaf to native
  # input: no pointer, mouse or key event arrives and nothing raises (the
  # fault behind fill_verified, and behind the scripted Turbo visit in
  # turbo_snapshots_test). Clicks natively, and when the page saw nothing,
  # clicks by script, so the control is exercised either way and never
  # twice. For controls that stay on the page: a click that navigates away
  # takes the listener with it.
  def click_verified(element)
    page.execute_script(<<~JS, element)
      window.clickSeen = false
      arguments[0].addEventListener("click", () => { window.clickSeen = true }, { once: true, capture: true })
    JS
    element.click
    page.execute_script("arguments[0].click()", element) unless page.evaluate_script("window.clickSeen")
  end

  private

  # Chromedriver intermittently eats synthesized keystrokes on this page (the
  # value reads back empty even to Capybara), and the form then blocks its own
  # submit on the empty required field. The login form is plain HTML with no
  # input listeners, so writing the value directly is equivalent and immune.
  def fill_verified(id, value)
    find_by_id(id) # wait for the element before scripting against it
    10.times do
      page.execute_script(<<~JS)
        const el = document.getElementById(#{id.to_json});
        el.value = #{value.to_json};
        el.dispatchEvent(new Event("input", { bubbles: true }));
        el.dispatchEvent(new Event("change", { bubbles: true }));
      JS
      return if page.evaluate_script("document.getElementById(#{id.to_json}).value") == value

      sleep 0.2
    end
    flunk "could not fill ##{id}"
  end
end
