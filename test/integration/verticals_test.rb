# frozen_string_literal: true

require "test_helper"

class VerticalsTest < ActionDispatch::IntegrationTest
  test "guest can view barbershops hub" do
    get vertical_path("barbershops")

    assert_response :success
    assert_select "h1", text: /Rocketbox for barbershops/i
    assert_select "a[href='#{Product::AUDIT_PATH}']", text: "Get started for free"
    assert_select "#guide-heading", text: "Guide"
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}'] figure.bg-teal-800"
    assert_select "a[href='#{new_subscribe_path}']", count: 0
    assert_select "[aria-label='Fade House Google Maps listing']", count: 0
    assert_select "#how-heading", count: 0
  end

  test "guest can view language-schools hub" do
    get vertical_path("language-schools")

    assert_response :success
    assert_select "h1", text: /Rocketbox for language schools/i
    assert_select "a[href='#{Product::AUDIT_PATH}']", text: "Get started for free"
    assert_select "#guide-heading", text: "Guide"
    assert_select "a[href='#{vertical_guide_path("language-schools", guides(:language_school))}'] figure.bg-indigo-900"
  end

  test "unknown vertical returns not found" do
    get "/nail-salons"

    assert_response :not_found
  end

  test "legacy use-case URL redirects to vertical hub" do
    get "/use-cases/barbershops"

    assert_redirected_to "/barbershops"
    assert_equal 301, response.status
  end

  test "legacy use-case URL for language-schools redirects" do
    get "/use-cases/language-schools"

    assert_redirected_to "/language-schools"
    assert_equal 301, response.status
  end

  test "dropped use-case URL returns not found" do
    get "/use-cases/nail-salons"

    assert_response :not_found
  end

  test "reserved paths are not captured as verticals" do
    get pricing_path

    assert_redirected_to "/"
    assert_equal 301, response.status
  end

  test "primary nav brand is a vertical dropdown" do
    get vertical_path("barbershops")

    assert_response :success
    assert_select "nav[aria-label='Primary']", text: /Rocketbox/
    assert_select "nav[aria-label='Primary'] button[popovertarget='vertical-menu']",
                  text: /for barbershops\s*💈/i
    assert_select "nav[aria-label='Primary'] button[popovertarget='vertical-menu']",
                  text: /Rocketbox/, count: 0
    assert_select "#vertical-menu[popover] a[href='#{vertical_path("barbershops")}'][aria-selected='true']",
                  text: /💈\s*for barbershops/i
    assert_select "#vertical-menu[popover] a[href='#{vertical_path("language-schools")}']",
                  text: /📚\s*for language schools/i
    assert_select "nav[aria-label='Primary'] a[href='#{sign_in_path}']", text: "Login"
  end

  test "primary nav dropdown reflects the current vertical" do
    get vertical_path("language-schools")

    assert_response :success
    assert_select "nav[aria-label='Primary'] button[popovertarget='vertical-menu']",
                  text: /for language schools\s*📚/i
    assert_select "nav[aria-label='Primary'] button[popovertarget='vertical-menu']",
                  text: /Rocketbox/, count: 0
    assert_select "#vertical-menu[popover] a[href='#{vertical_path("language-schools")}'][aria-selected='true']",
                  text: /📚\s*for language schools/i
  end
end
