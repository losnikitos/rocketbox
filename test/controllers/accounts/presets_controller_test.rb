# frozen_string_literal: true

require "test_helper"

class Accounts::PresetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
  end

  test "guide promo timeline renders for admin" do
    get preset_url("guide-promo")
    assert_response :success
    assert_select "[data-controller=guide-promo-timeline]"
    assert_select "[data-guide-promo-timeline-target=json]"
    assert_select "button[data-action='guide-promo-timeline#copy']", text: "Copy JSON"
    assert_select "a[href=?]", posts_path
    assert_match(/GSAP/, response.body)
  end

  test "sticker seed assets are served inline" do
    get sticker_preset_url("guide-promo", sticker: "confused")
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "unknown sticker is not found" do
    get sticker_preset_url("guide-promo", sticker: "missing")
    assert_response :not_found
  end

  test "non-admin is redirected" do
    sign_in_as(users(:lazaro_nixon))
    get preset_url("guide-promo")
    assert_redirected_to root_url
  end
end
