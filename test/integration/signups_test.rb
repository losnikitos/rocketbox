# frozen_string_literal: true

require "test_helper"

class SignupsTest < ActionDispatch::IntegrationTest
  test "sign up remembers audit product intent by default" do
    get sign_up_path

    assert_response :success
    assert_equal Product::AUDIT, session[:product_intent]
  end

  test "sign up accepts explicit product_intent" do
    get sign_up_path(product_intent: Product::SMM)

    assert_response :success
    assert_equal Product::SMM, session[:product_intent]
  end

  test "sign up ignores unknown product_intent" do
    get sign_up_path(product_intent: "widgets")

    assert_response :success
    assert_equal Product::AUDIT, session[:product_intent]
  end

  test "sign up with vertical=barbershops stores vertical and audit intent" do
    get sign_up_path(vertical: "barbershops")

    assert_response :success
    assert_equal Product::AUDIT, session[:product_intent]
    assert_equal "barbershops", session[:vertical]
  end
end
