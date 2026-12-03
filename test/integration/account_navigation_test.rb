# frozen_string_literal: true

require "test_helper"

class AccountNavigationTest < ActionDispatch::IntegrationTest
  test "logged out header shows sign in and get started" do
    get root_url

    assert_response :success
    assert_select "a[href=?]", sign_in_path, minimum: 1
    assert_select "a[href=?]", sign_up_path(product_intent: Product::AUDIT), text: /Get started for free/
  end

  test "logged in landing header links to dashboard" do
    user = sign_in_as(users(:lazaro_nixon))

    get root_url

    assert_response :success
    assert_select "a[href=?]", app_path, text: "Go to Dashboard"
    assert_select "form[action=?]", session_path(user.sessions.last), count: 0
  end

  test "app library has primary Library nav and links to profile" do
    sign_in_as(users(:lazaro_nixon))

    get library_folders_url("inbox")

    assert_response :success
    assert_select "h1", "Inbox"
    assert_select "a[aria-label='Rocketbox home'][href=?]", root_path
    assert_select "nav[aria-label='Primary'] a[href=?][aria-current=page]", library_folders_path("inbox"), text: /Inbox/
    assert_select "nav[aria-label='Primary'] details[open] > summary", text: /SMM/
    assert_select "nav[aria-label='Primary'] details[open] > summary", text: /Business/
    assert_select "nav[aria-label='Primary'] a[href=?]", business_path, text: "Business"
    assert_select "nav[aria-label='Primary'] a[href=?]", profile_settings_path, text: "Profile"
    assert_select "[aria-label='Folder tree'] a[href=?]", library_folders_path("inbox", "interior")
    %w[photobank prompts ready reviews].each do |slug|
      assert_select "[aria-label='Folder tree'] a[href=?]", library_folders_path(slug), count: 0
    end
    assert_select "nav[aria-label='Primary'] a[href=?]", rubrics_path, text: "Schedule"
    assert_select "nav[aria-label='Primary'] a[href=?]", layers_path, count: 0
    assert_select "nav[aria-label='Primary']", text: /Workflows/, count: 0
    assert_select "nav[aria-label='Primary'] a[href=?]", onboarding_path, text: "Onboarding"
    assert_select "a[href='/jobs']", count: 0
    assert_select "a[href='/admin']", count: 0
    assert_select "[data-controller='env-switcher']", count: 0
    assert_select "aside button[aria-label='Search'][data-action='command-panel#open']"
    assert_select "dialog#command-panel" do
      [ jobs_path, reviews_path, links_path, services_path, library_folders_path("inbox") ].each { assert_select "a[href=?]", it }
      assert_select "a[href=?][data-label='Inbox / Interior']", library_folders_path("inbox", "interior")
      assert_select "a[href=?]", library_folders_path("reviews"), count: 0
      assert_select "a[href=?]", library_folders_path("prompts", "shots"), count: 0
      assert_select "a[href=?]", library_folders_path("photobank"), count: 0
      assert_select "a[href=?]", library_folders_path("ready"), count: 0
      assert_select "a[href=?]", layers_path, count: 0
      assert_select "a[href=?]", workflows_path, count: 0
    end
  end

  test "business page shows primary Business nav" do
    sign_in_as(users(:lazaro_nixon))

    get business_url

    assert_response :success
    assert_select "h1", "Business"
    assert_select "nav[aria-label='Primary'] a[href=?][aria-selected='true']", business_path, text: /Business/
    assert_select "nav[aria-label='Primary'] details[open] > summary", text: /SMM/, count: 0
    assert_select "nav[aria-label='Primary'] details > summary", text: /SMM/
    assert_select "nav[aria-label='Primary'] a[href=?]", profile_settings_path, text: "Profile"
  end

  test "onboarding shows the exact WhatsApp messages per step" do
    admin = users(:admin_user)
    admin.update!(whatsapp_phone: "447000000000", whatsapp_pending_question: "interior_front")
    sign_in_as(admin)

    get onboarding_url(account: admin.id)
    assert_response :success
    assert_select "li[aria-current='step']", count: 1, text: /Interior photos/
    assert_select "li[aria-current='step'] button", text: "Ask in chat"
    assert_select "[popover] p", text: /Instagram’s connected/
    assert_select "[popover] p", text: /stand by the windows/

    get onboarding_url(tab: "media", account: admin.id)
    assert_response :success
    assert_select "[popover] p", text: /stand by the windows/
  end

  test "admin sees onboarding link in primary nav" do
    admin = sign_in_as(users(:admin_user))
    workflow = Workflow.create!(name: "Story maker")

    get library_folders_url("inbox", account: admin.id)

    assert_response :success
    assert_select "nav[aria-label='Primary'] a[href=?]", profile_settings_path(account: admin.id), text: "Profile"
    assert_select "nav[aria-label='Primary'] a[href=?]", onboarding_path(account: admin.id), text: "Onboarding"
    %w[photobank prompts ready reviews].each do |slug|
      assert_select "[aria-label='Folder tree'] a[href=?]", library_folders_path(slug, account: admin.id)
    end
    assert_select "nav[aria-label='Primary'] a[href=?]", layers_path(account: admin.id), text: "Layers"
    assert_select "nav[aria-label='Primary'] details[open] > summary", text: /SMM/
    assert_select "nav[aria-label='Primary'] details[open] > summary", text: /Business/, count: 0
    assert_select "nav[aria-label='Primary'] a[href='/jobs']", text: /Jobs/
    assert_select "nav[aria-label='Primary'] a[href='/admin']", text: /Active Admin/
    assert_select "select#account_user_id"
    assert_select "[data-controller='env-switcher'][hidden] [data-origin='https://rocketbox.plus']", text: "Production"
    assert_select "dialog#command-panel a[href=?]", workflows_path(account: admin.id), text: "Workflows"
    assert_select "dialog#command-panel a[href=?][data-label='Story maker']", workflow_path(workflow, account: admin.id)
  end

  test "profile page has no tabs and sidebar log out" do
    user = sign_in_as(users(:lazaro_nixon))

    get profile_settings_url

    assert_response :success
    assert_select "h1", "Profile"
    assert_select "input[name='user[whatsapp_phone]']", count: 0
    assert_select "nav[aria-label='Primary'] a[href=?][aria-selected='true']", profile_settings_path, text: /Profile/
    assert_select "nav[aria-label='Secondary']", count: 0
    assert_select "aside form[action=?]", session_path(user.sessions.last) do
      assert_select "button", "Log out"
    end
  end

  test "whatsapp page without a phone shows a one-time START link" do
    user = sign_in_as(users(:lazaro_nixon))

    get whatsapp_url

    assert_response :success
    assert_select "nav[aria-label='Primary'] a[href=?][aria-selected='true']", whatsapp_path, text: /WhatsApp/
    assert_select "input[name='user[whatsapp_phone]']", count: 0
    assert_select "h2", "Connect WhatsApp"
    code = user.reload.whatsapp_link_code
    assert code.present?
    assert_select "a[href=?]", "https://wa.me/#{WhatsappCloud.display_phone}?text=START_#{code}"
  end

  test "whatsapp page shows the connected phone and disconnects it" do
    user = sign_in_as(users(:lazaro_nixon))
    user.update!(whatsapp_phone: "15551234567", whatsapp_pending_question: "email")

    get whatsapp_url

    assert_select "p", /Connected: \+15551234567/
    assert_select "a[href^='https://wa.me/']", count: 0
    assert_select "form[action=?] button", whatsapp_path, text: "Disconnect"

    delete whatsapp_url

    assert_redirected_to whatsapp_url
    user.reload
    assert_nil user.whatsapp_phone
    assert_nil user.whatsapp_pending_question
  end

  test "instagram page is selected in nav with sidebar log out" do
    user = sign_in_as(users(:lazaro_nixon))

    get instagram_profile_url

    assert_response :success
    assert_select "h1", "Your profile"
    assert_select "nav[aria-label='Primary'] a[href=?][aria-selected='true']", instagram_profile_path, text: "Instagram"
    assert_select "aside form[action=?]", session_path(user.sessions.last) do
      assert_select "button", "Log out"
    end
  end

  test "subscription page shows billing controls and sidebar log out" do
    user = sign_in_as(users(:lazaro_nixon))

    get subscription_url

    assert_response :success
    assert_select "h1", "Subscription"
    assert_select "nav[aria-label='Primary'] a[href=?]", subscription_path, count: 0
    assert_select "aside form[action=?]", session_path(user.sessions.last) do
      assert_select "button", "Log out"
    end
  end

  test "non-admin cannot see admin subscription controls" do
    sign_in_as(users(:lazaro_nixon))

    get subscription_url

    assert_response :success
    assert_select "h3", text: "Admin controls", count: 0
    assert_select "form[action=?]", subscription_status_path, count: 0
  end

  test "admin can adjust their own subscription status" do
    admin = sign_in_as(users(:admin_user))

    get subscription_url(account: admin.id)

    assert_response :success
    assert_select "h3", "Admin controls"
    assert_select "form[action=?]", subscription_status_path(account: admin.id)

    patch subscription_status_path, params: { subscription_status: "trialing" }
    assert_redirected_to subscription_path(account: admin.id)

    admin.subscription.reload
    assert_equal "trialing", admin.subscription.status
    assert admin.subscription.active?
  end

  test "non-admin cannot update subscription status" do
    user = sign_in_as(users(:lazaro_nixon))

    patch subscription_status_path, params: { subscription_status: "active" }
    assert_redirected_to subscription_path

    user.subscription.reload
    assert_not user.subscription.active?
    assert_nil user.subscription.status
  end
end
