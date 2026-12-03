# frozen_string_literal: true

require "test_helper"

class Accounts::AuditInputsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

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

  test "owner sees checklist without SMM onboarding chrome" do
    sign_in_as(@owner)

    get audit_inputs_url

    assert_response :success
    assert_match "Business audit", response.body
    assert_match "Fade House", response.body
    assert_match "More walk-ins", response.body
    assert_match "+447700900111", response.body
    assert_select "a", text: "Mark inputs ready", count: 0
    assert_no_match "Instagram Autopilot", response.body
    assert_no_match "Send dashboard link", response.body
  end

  test "owner can fill wishes while awaiting_admin" do
    sign_in_as(@owner)

    patch audit_inputs_url, params: { business_audit: { wishes: "Better exterior photos" } }

    assert_redirected_to audit_inputs_path
    assert_equal "Better exterior photos", @audit.reload.wishes
  end

  test "owner cannot mark inputs ready" do
    sign_in_as(@owner)

    assert_no_enqueued_jobs(only: GenerateBusinessAuditJob) do
      post ready_audit_inputs_url
    end

    assert_redirected_to audit_inputs_path
    assert_predicate @audit.reload, :awaiting_admin?
    assert_match "Only admins", flash[:alert]
  end

  test "owner becomes read-mostly after inputs_ready" do
    @audit.update!(status: :generating, inputs_ready_at: Time.current, generating_started_at: Time.current)
    sign_in_as(@owner)

    patch audit_inputs_url, params: { business_audit: { wishes: "Should not save" } }

    assert_redirected_to audit_inputs_path
    assert_match "locked", flash[:alert]
    assert_equal "More walk-ins", @audit.reload.wishes
  end

  test "admin can enrich profile and mark inputs ready" do
    sign_in_as(users(:admin_user))

    get audit_inputs_url(account: @owner.id)
    assert_response :success
    assert_match "Mark inputs ready", response.body

    patch audit_inputs_url(account: @owner.id), params: {
      business_audit: { wishes: "Admin wishes", notes: "Need better logo" },
      user: { business_name: "Fade House London", address: "1 High St" }
    }

    assert_redirected_to audit_inputs_url(account: @owner.id)
    @audit.reload
    @owner.reload
    assert_equal "Admin wishes", @audit.wishes
    assert_equal "Need better logo", @audit.notes
    assert_equal "Fade House London", @owner.business_name
    assert_equal "1 High St", @owner.address

    assert_enqueued_with(job: GenerateBusinessAuditJob, args: [ @audit.id ]) do
      post ready_audit_inputs_url(account: @owner.id)
    end

    assert_redirected_to audit_inputs_url(account: @owner.id)
    @audit.reload
    assert_predicate @audit, :generating?
    assert_not_nil @audit.inputs_ready_at
    assert_not_nil @audit.generating_started_at
  end

  test "admin can still edit after inputs_ready" do
    @audit.update!(status: :generating, inputs_ready_at: Time.current, generating_started_at: Time.current)
    sign_in_as(users(:admin_user))

    patch audit_inputs_url(account: @owner.id), params: {
      business_audit: { notes: "Still enriching" }
    }

    assert_redirected_to audit_inputs_url(account: @owner.id)
    assert_equal "Still enriching", @audit.reload.notes
  end
end

