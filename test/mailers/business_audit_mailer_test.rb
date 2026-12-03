# frozen_string_literal: true

require "test_helper"

class BusinessAuditMailerTest < ActionMailer::TestCase
  test "submitted" do
    audit = business_audits(:lazaro_intake)
    audit.update!(status: :awaiting_admin, submitted_at: Time.current)
    user = audit.user

    mail = BusinessAuditMailer.with(audit:, to: "admin@example.com").submitted

    assert_equal [ "admin@example.com" ], mail.to
    assert_match user.account_label, mail.subject
    assert_match "Open guide request", mail.body.encoded
    assert_match %r{/internal/guide_requests/#{audit.id}}, mail.body.encoded
    assert_match "vertical=barbershops", mail.body.encoded
  end
end
