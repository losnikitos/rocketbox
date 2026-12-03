# frozen_string_literal: true

require "test_helper"

class Internal::HomesControllerTest < ActionDispatch::IntegrationTest
  test "hub Switch links to the other vertical via ?vertical=" do
    sign_in_as(users(:admin_user))
    schools = Vertical.find("language-schools")
    shops = Vertical.find("barbershops")

    get internal_url(vertical: schools)
    assert_response :success
    assert_select "a[href=?]", internal_path(vertical: shops), text: "Switch to #{shops.name}"
  end

  test "non-admin cannot open /internal" do
    sign_in_as(users(:lazaro_nixon))

    get internal_url
    assert_redirected_to root_url
  end
end
