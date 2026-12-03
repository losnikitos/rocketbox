# frozen_string_literal: true

require "test_helper"

class Accounts::AuditsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:lazaro_nixon)
    @owner.update!(
      product_intent: Product::AUDIT,
      email: "shop@example.com",
      verified: true,
      whatsapp_phone: "447700900111",
      business_name: "Fade House"
    )
    @audit = business_audits(:lazaro_intake)
    @audit.update!(status: :awaiting_admin, submitted_at: 1.hour.ago, wishes: "More walk-ins")
  end

  test "owner sees preparing state without admin checklist chrome" do
    sign_in_as(@owner)

    get audit_url

    assert_response :success
    assert_match "Your audit is being prepared", response.body
    assert_match "animate-spin", response.body
    assert_no_match "Mark inputs ready", response.body
    assert_no_match "Fill gaps", response.body
    assert_no_match "Admin enrich", response.body
    assert_no_match "Instagram Autopilot", response.body
    assert_no_match "Checklist", response.body
  end

  test "owner still preparing while generating" do
    @audit.update!(status: :generating, inputs_ready_at: Time.current, generating_started_at: Time.current)
    sign_in_as(@owner)

    get audit_url

    assert_response :success
    assert_match "Your audit is being prepared", response.body
  end

  test "owner sees teaser stub when ready" do
    @audit.update!(status: :ready, approved_at: Time.current)
    sign_in_as(@owner)

    get audit_url

    assert_response :success
    assert_match "Audit preview", response.body
    assert_match "Teaser content lands here", response.body
    assert_no_match "Your audit is being prepared", response.body
  end

  test "owner sees unlocked stub when paid" do
    @audit.update!(status: :unlocked, paid_at: Time.current, approved_at: Time.current)
    sign_in_as(@owner)

    get audit_url

    assert_response :success
    assert_match "Your audit", response.body
    assert_match "Full unlocked guide lands here", response.body
  end

  test "nav labels Audit not Audit inputs" do
    sign_in_as(@owner)

    get audit_url

    assert_select "a", text: "Audit"
    assert_select "a", text: "Audit inputs", count: 0
  end
end
