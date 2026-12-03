# frozen_string_literal: true

require "test_helper"

class Accounts::GuideRequestsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @owner = users(:lazaro_nixon)
    @owner.update!(
      product_intent: Product::AUDIT,
      email: "shop@example.com",
      verified: true,
      whatsapp_phone: "447700900111",
      business_name: "Fade House",
      homepage_url: "https://fadehouse.example"
    )
    @audit = business_audits(:lazaro_intake)
    @audit.update!(status: :awaiting_admin, submitted_at: 1.hour.ago, wishes: "More walk-ins")
    @admin = users(:admin_user)
  end

  test "non-admin cannot open guide requests" do
    sign_in_as(@owner)

    get guide_requests_url(vertical: "barbershops")

    assert_redirected_to "/"
    assert_match "do not have access", flash[:alert]
  end

  test "admin index lists guide requests for vertical" do
    sign_in_as(@admin)

    get guide_requests_url(vertical: "barbershops")

    assert_response :success
    assert_match "Fade House", response.body
    assert_match "Awaiting admin", response.body
  end

  test "admin show has image grids and form without guidance copy" do
    sign_in_as(@admin)

    get guide_request_url(@audit, vertical: "barbershops")

    assert_response :success
    assert_match "Images", response.body
    assert_match "Exterior", response.body
    assert_match "Interior", response.body
    assert_match "Details", response.body
    assert_match "Mark inputs ready", response.body
    assert_select "input[name='user[business_name]']"
    assert_select "input[name='links[instagram_url]']"
    assert_select "input[name='links[maps_url]']"
    assert_select "input[name='user[homepage_url]']"
    assert_select "textarea[name='business_audit[wishes]']"
    assert_select "textarea[name='business_audit[notes]']"
    assert_no_match "Fill gaps", response.body
    assert_no_match "admin enrich", response.body
    assert_no_match(/Gaps can be filled/i, response.body)
  end

  test "admin can update profile links wishes and notes" do
    sign_in_as(@admin)

    patch guide_request_url(@audit, vertical: "barbershops"), params: {
      business_audit: { wishes: "Admin wishes", notes: "Need better logo" },
      user: { business_name: "Fade House London", homepage_url: "https://fadehouse.london", address: "1 High St" },
      links: {
        instagram_url: "@fadehouse",
        maps_url: "https://maps.google.com/?cid=99"
      }
    }

    assert_redirected_to guide_request_url(@audit, vertical: "barbershops")
    @audit.reload
    @owner.reload
    assert_equal "Admin wishes", @audit.wishes
    assert_equal "Need better logo", @audit.notes
    assert_equal "Fade House London", @owner.business_name
    assert_equal "1 High St", @owner.address
    assert_equal "https://fadehouse.london", @owner.homepage_url
    urls = @owner.links.reload.map(&:url)
    assert_includes urls, "https://www.instagram.com/fadehouse"
    assert_includes urls, "https://maps.google.com/?cid=99"
  end

  test "admin mark inputs ready enqueues generation" do
    sign_in_as(@admin)

    assert_enqueued_with(job: GenerateBusinessAuditJob, args: [ @audit.id ]) do
      post ready_guide_request_url(@audit, vertical: "barbershops")
    end

    assert_redirected_to guide_request_url(@audit, vertical: "barbershops")
    @audit.reload
    assert_predicate @audit, :generating?
    assert_not_nil @audit.inputs_ready_at
    assert_not_nil @audit.generating_started_at
  end

  test "owner cannot mark inputs ready on guide request" do
    sign_in_as(@owner)

    assert_no_enqueued_jobs(only: GenerateBusinessAuditJob) do
      post ready_guide_request_url(@audit, vertical: "barbershops")
    end

    assert_redirected_to "/"
    assert_predicate @audit.reload, :awaiting_admin?
  end

  test "wrong vertical redirects to audit vertical" do
    sign_in_as(@admin)

    get guide_request_url(@audit, vertical: "language-schools")

    assert_redirected_to guide_request_url(@audit, vertical: "barbershops")
  end
end
