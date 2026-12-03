# frozen_string_literal: true

require "test_helper"

class PricingTest < ActionDispatch::IntegrationTest
  test "pricing redirects home and is not linked from header or footer" do
    get pricing_path

    assert_redirected_to "/"
    assert_equal 301, response.status

    get root_path

    assert_response :success
    assert_select "a[href='#{pricing_path}']", count: 0
    assert_select "nav[aria-label='Primary']", text: /Pricing/, count: 0
    assert_select "nav[aria-label='Product']", count: 0
  end
end
