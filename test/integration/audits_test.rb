# frozen_string_literal: true

require "test_helper"

class AuditsTest < ActionDispatch::IntegrationTest
  test "guest can view barbershops audit landing" do
    get vertical_audit_path("barbershops")

    assert_response :success
    assert_select "h1", text: /missing/i
    assert_select "a[href='#{vertical_audit_quiz_path("barbershops")}']", text: /Start your audit/
  end

  test "unknown audit vertical returns not found" do
    get "/language-schools/audit"

    assert_response :not_found
  end
end
