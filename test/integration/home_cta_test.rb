# frozen_string_literal: true

require "test_helper"

class HomeCtaTest < ActionDispatch::IntegrationTest
  test "home shows get started CTA" do
    get root_path

    assert_response :success
    assert_select "h1", text: /\ARocketbox\z/
    assert_select "a[href='#{Product::AUDIT_PATH}']", text: "Get started for free"
    assert_select "a[href='#{new_subscribe_path}']", count: 0
    assert_select "form[action='#{subscription_checkout_path}']", count: 0
  end

  test "home is a half-empty shell without SMM proof demos" do
    get root_path

    assert_response :success
    assert_select "section[aria-labelledby='proof-heading']", count: 0
    assert_select "#demo-heading", count: 0
    assert_select "#deliverables-heading", count: 0
    assert_select "[data-controller='demo']", count: 0
    assert_select "a[href='#{vertical_path("barbershops")}']", text: "Barbershops"
    assert_select "a[href='#{vertical_path("language-schools")}']", text: "Language schools"
  end
end
