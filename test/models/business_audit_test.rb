# frozen_string_literal: true

require "test_helper"

class BusinessAuditTest < ActiveSupport::TestCase
  setup { @user = users(:admin_user) }

  test "defaults to intake for barbershops" do
    audit = @user.business_audits.create!

    assert_equal "intake", audit.status
    assert_equal "barbershops", audit.vertical_slug
    assert audit.open?
    assert_equal Vertical.find("barbershops"), audit.vertical
  end

  test "rejects non-barbershop verticals" do
    audit = @user.business_audits.new(vertical_slug: "language-schools")

    assert_not audit.valid?
    assert_includes audit.errors[:vertical_slug], "is not included in the list"
  end

  test "allows only one open audit per user" do
    @user.business_audits.create!(status: :intake)
    duplicate = @user.business_audits.new(status: :awaiting_admin)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user], "already has an open business audit"
  end

  test "allows a new open audit after the previous one is unlocked" do
    @user.business_audits.create!(status: :unlocked, paid_at: Time.current)
    next_audit = @user.business_audits.create!(status: :intake)

    assert next_audit.persisted?
    assert_equal 2, @user.business_audits.count
  end

  test "fixture audit is open in intake" do
    audit = business_audits(:lazaro_intake)

    assert_predicate audit, :intake?
    assert_predicate audit, :open?
    assert_equal users(:lazaro_nixon), audit.user
  end

  test "ready_to_submit requires email and whatsapp phone" do
    user = User.create!(product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    assert_not audit.ready_to_submit?

    user.update!(email: "shop@example.com")
    assert_not audit.ready_to_submit?

    user.update!(whatsapp_phone: "447700900999")
    assert_predicate audit, :ready_to_submit?
  end

  test "submit! moves to awaiting_admin" do
    user = User.create!(email: "ready@example.com", whatsapp_phone: "447700900998", product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    audit.submit!

    assert_predicate audit, :awaiting_admin?
    assert_not_nil audit.submitted_at
  end

  test "submit! raises when contact gates fail" do
    user = User.create!(product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    assert_raises(ArgumentError) { audit.submit! }
    assert_predicate audit.reload, :intake?
  end

  test "ensure_for! reuses open audit" do
    first = BusinessAudit.ensure_for!(@user)
    second = BusinessAudit.ensure_for!(@user)

    assert_equal first, second
  end
end

