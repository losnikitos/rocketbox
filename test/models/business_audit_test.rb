# frozen_string_literal: true

require "test_helper"

class BusinessAuditTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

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

  test "submit! moves to awaiting_admin and emails admins" do
    user = User.create!(email: "ready@example.com", whatsapp_phone: "447700900998", product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    assert_enqueued_emails 1 do
      audit.submit!
    end

    assert_predicate audit, :awaiting_admin?
    assert_not_nil audit.submitted_at
  end

  test "submit! raises when contact gates fail" do
    user = User.create!(product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    assert_raises(ArgumentError) { audit.submit! }
    assert_predicate audit.reload, :intake?
  end

  test "inputs_ready! moves to generating and enqueues generate job" do
    user = User.create!(email: "gen@example.com", whatsapp_phone: "447700900994", product_intent: Product::AUDIT)
    audit = user.business_audits.create!(
      status: :awaiting_admin,
      submitted_at: Time.current,
      generation_error: "previous failure"
    )

    assert_enqueued_with(job: GenerateBusinessAuditJob, args: [ audit.id ]) do
      audit.inputs_ready!
    end

    assert_predicate audit, :generating?
    assert_not_nil audit.inputs_ready_at
    assert_not_nil audit.generating_started_at
    assert_nil audit.generation_error
  end

  test "ready_for_review? requires a rule and before per chapter" do
    audit = business_audits(:lazaro_intake)
    audit.update!(status: :generating)
    assert_not audit.ready_for_review?

    chapters = guides(:barbershop).chapters.includes(:rules)
    chapters.each_with_index do |chapter, index|
      media = users(:lazaro_nixon).library_media.create!(kind: "photo", folder: folders(:exterior))
      media.file.attach(io: file_fixture("logo.png").open, filename: "c#{index}.jpg", content_type: "image/png")
      rule = audit.audit_rules.create!(guide_rule: chapter.rules.first, position: index + 1)
      rule.examples.create!(before_media: media, position: 1)
    end

    assert_predicate audit, :ready_for_review?
    audit.mark_review!
    assert_predicate audit, :review?
  end


  test "inputs_ready! raises unless awaiting_admin" do
    user = User.create!(email: "early@example.com", whatsapp_phone: "447700900993", product_intent: Product::AUDIT)
    audit = user.business_audits.create!

    assert_raises(ArgumentError) { audit.inputs_ready! }
    assert_predicate audit.reload, :intake?
  end

  test "ensure_for! reuses open audit" do
    first = BusinessAudit.ensure_for!(@user)
    second = BusinessAudit.ensure_for!(@user)

    assert_equal first, second
  end

  test "sync_intake! ensures audit and submits when gates met" do
    user = User.create!(email: "sync@example.com", whatsapp_phone: "447700900997", product_intent: Product::AUDIT)

    audit = BusinessAudit.sync_intake!(user)

    assert_predicate audit, :awaiting_admin?
    assert_equal audit, user.open_business_audit
  end

  test "sync_intake! is a no-op for smm intent" do
    user = User.create!(email: "smm@example.com", whatsapp_phone: "447700900996", product_intent: Product::SMM)

    assert_nil BusinessAudit.sync_intake!(user)
    assert_nil user.open_business_audit
  end

  test "sync_intake! does not double-submit" do
    user = User.create!(email: "once@example.com", whatsapp_phone: "447700900995", product_intent: Product::AUDIT)
    first = BusinessAudit.sync_intake!(user)
    submitted_at = first.submitted_at

    second = BusinessAudit.sync_intake!(user)

    assert_equal first, second
    assert_equal submitted_at.to_i, second.submitted_at.to_i
  end
end

