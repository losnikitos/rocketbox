# frozen_string_literal: true

require "test_helper"

class Studio::VerticalsControllerTest < ActionDispatch::IntegrationTest
  test "hub Switch links to the other vertical path" do
    sign_in_as(users(:admin_user))
    schools = Vertical.find("language-schools")
    shops = Vertical.find("barbershops")

    get studio_vertical_url(schools)
    assert_response :success
    assert_select "a[href=?]", studio_vertical_path(shops), text: "Switch to #{shops.name}"
    assert_select "a[href=?]", "/studio?vertical=#{schools.slug}", count: 0
    assert_select "a[href=?]", "/studio", count: 0
  end
end
