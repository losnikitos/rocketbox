# frozen_string_literal: true

require "test_helper"

class SaveBusinessTest < ActiveSupport::TestCase
  test "writes the stated name and leaves phone untouched" do
    user = users(:lazaro_nixon)
    user.update!(business_name: nil, phone: "555", product_intent: Product::SMM)

    SaveBusiness.new(user:).execute(business_name: "Wick Lane Barbershop")

    user.reload
    assert_equal "Wick Lane Barbershop", user.business_name
    assert_equal "555", user.phone
  end

  test "saves email and submits audit when whatsapp phone is present" do
    user = User.create!(whatsapp_phone: "447700900111", product_intent: Product::AUDIT)
    BusinessAudit.ensure_for!(user)

    brief = SaveBusiness.new(user:).execute(email: "Owner@FadeHouse.test")

    user.reload
    assert_equal "owner@fadehouse.test", user.email
    assert_predicate user.open_business_audit, :awaiting_admin?
    assert_includes brief, "Audit intake: SUBMITTED"
  end

  test "rejects email that belongs to another account" do
    users(:lazaro_nixon).update!(email: "taken@example.com")
    user = User.create!(whatsapp_phone: "447700900112", product_intent: Product::AUDIT)

    result = SaveBusiness.new(user:).execute(email: "taken@example.com")

    assert_match(/already has a Rocketbox account/i, result[:error])
    assert_nil user.reload.email
  end
end
