# frozen_string_literal: true

require "test_helper"

class Accounts::StorybookControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:lazaro_nixon)
    @admin = users(:admin_user)
  end

  test "guest is sent to sign in" do
    get storybook_url

    assert_redirected_to "/sign_in"
  end

  test "owner cannot open storybook" do
    sign_in_as(@owner)

    get storybook_url

    assert_redirected_to root_url
  end

  test "admin lists parked SMM landings" do
    sign_in_as(@admin)

    get storybook_url(account: @owner.id)

    assert_response :success
    assert_select "h1", text: "Storybook"
    assert_select "a[href=?]", storybook_page_path("home", account: @owner.id), text: /Home \(SMM\)/
    assert_select "a[href=?]", storybook_page_path("barbershops", account: @owner.id), text: /Barbershops/
    assert_select "nav[aria-label='Primary'] a[aria-selected=true]", text: "Storybook"
  end

  test "admin can view parked home with SMM proof" do
    sign_in_as(@admin)

    get storybook_page_url("home", account: @owner.id)

    assert_response :success
    assert_select "h1", text: /handle marketing/i
    assert_select "section[aria-labelledby='proof-heading']"
    assert_select "#demo-heading", text: "Demo"
    assert_select "#deliverables-heading", text: "Deliverables"
    assert_select "[data-controller='demo']"
    assert_select "img[src='/barbershops/alan.jpg']"
    assert_select "video[src='/barbershops/alan.mp4']"
  end

  test "admin can view parked barbershops hub" do
    sign_in_as(@admin)

    get storybook_page_url("barbershops", account: @owner.id)

    assert_response :success
    assert_select "h1", text: /fade/
    assert_select "#how-heading", text: "How it works"
    assert_select "[aria-label='Fade House Google Maps listing']"
    assert_select "#guide-heading", text: "Guide"
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}'] figure.bg-teal-800"
  end

  test "unknown storybook page is not found" do
    sign_in_as(@admin)

    get "/app/storybook/pricing?account=#{@owner.id}"

    assert_response :not_found
  end
end
