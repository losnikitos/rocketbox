# frozen_string_literal: true

require "test_helper"

class AuditQuizzesTest < ActionDispatch::IntegrationTest
  setup do
    @vertical = "barbershops"
  end

  test "starting quiz creates signed-in user with audit intent and intake audit" do
    get vertical_audit_quiz_path(@vertical)

    assert_response :success
    assert_select "h1", text: /shop called/i

    user = User.order(:id).last
    assert user.sessions.exists?
    assert_equal Product::AUDIT, user.product_intent
    assert_equal "intake", user.open_business_audit.status
    assert_equal "barbershops", user.open_business_audit.vertical_slug
  end

  test "business step saves name and advances" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    patch vertical_audit_quiz_step_path(@vertical, "business"), params: {
      audit: { business_name: "Fade House" }
    }

    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "website")
    assert_equal "Fade House", user.reload.business_name
  end

  test "photos land in inbox folders" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    patch vertical_audit_quiz_step_path(@vertical, "photos"), params: {
      audit: {
        exterior: fixture_file_upload("logo.png", "image/png"),
        interior: fixture_file_upload("logo.png", "image/png"),
        logo: fixture_file_upload("logo.png", "image/png")
      }
    }

    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "wishes")
    assert_equal 1, user.library_media.where(folder: folders(:exterior)).count
    assert_equal 1, user.library_media.where(folder: folders(:interior)).count
    assert_equal 1, user.library_media.where(folder: folders(:logo)).count
  end

  test "contact step shows WhatsApp link instead of a typed phone field" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    get vertical_audit_quiz_step_path(@vertical, "contact")

    assert_response :success
    assert_select "input[name='audit[email]']"
    assert_select "input[name='audit[phone]']", count: 0
    assert_select "a[href=?]", "https://wa.me/#{WhatsappCloud.display_phone}?text=START_#{user.reload.whatsapp_link_code}"
  end

  test "contact step names Get my guide in consent copy and has no consent checkbox" do
    get vertical_audit_quiz_path(@vertical)
    get vertical_audit_quiz_step_path(@vertical, "contact")

    assert_response :success
    assert_select "input[name='audit[marketing_consent]']", count: 0
    assert_select "input[type=checkbox]", count: 0
    assert_select "input[type=submit][value='Get my guide']"
    assert_match(/By clicking Get my guide you agree to receive email and WhatsApp updates/i, response.body)
  end

  test "submit without email is rejected" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last
    user.update!(whatsapp_phone: "447700900123")

    post vertical_audit_quiz_submit_path(@vertical), params: {
      audit: { email: "" }
    }

    assert_response :unprocessable_entity
    assert_equal "intake", user.open_business_audit.reload.status
    assert_match(/email/i, flash[:alert] || response.body)
  end

  test "submit without WhatsApp phone proof is rejected" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    post vertical_audit_quiz_submit_path(@vertical), params: {
      audit: { email: "owner@fadehouse.test" }
    }

    assert_response :unprocessable_entity
    assert_equal "intake", user.open_business_audit.reload.status
    assert_equal "owner@fadehouse.test", user.reload.email
    assert_nil user.whatsapp_phone
    assert_match(/WhatsApp/i, flash[:alert] || response.body)
  end

  test "submit with email and proven WhatsApp phone moves audit to awaiting_admin" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last
    user.update!(business_name: "Fade House", whatsapp_phone: "447700900123")

    post vertical_audit_quiz_submit_path(@vertical), params: {
      audit: { email: "owner@fadehouse.test" }
    }

    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "contact")
    follow_redirect!

    audit = user.open_business_audit.reload
    assert_equal "awaiting_admin", audit.status
    assert_not_nil audit.submitted_at
    assert_equal "owner@fadehouse.test", user.reload.email
    assert_equal "447700900123", user.whatsapp_phone
    assert_select "h1", text: /preparing your audit/i
    assert_select "a[href='#{app_path}']"

    get app_path
    assert_response :redirect
    follow_redirect!
    assert_response :success
  end

  test "website and social steps store links" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    patch vertical_audit_quiz_step_path(@vertical, "website"), params: {
      audit: { homepage_url: "fadehouse.example" }
    }
    patch vertical_audit_quiz_step_path(@vertical, "social"), params: {
      audit: {
        instagram_url: "@fadehouse",
        maps_url: "https://maps.google.com/?cid=1"
      }
    }

    user.reload
    assert_equal "https://fadehouse.example", user.homepage_url
    urls = user.links.pluck(:url)
    assert_includes urls, "https://fadehouse.example"
    assert_includes urls, "https://www.instagram.com/fadehouse"
    assert_includes urls, "https://maps.google.com/?cid=1"
  end

  test "skippable steps show Skip beside Continue; business and contact do not" do
    get vertical_audit_quiz_path(@vertical)

    {
      "website" => "social",
      "social" => "photos",
      "photos" => "wishes",
      "wishes" => "contact"
    }.each do |step, next_step|
      get vertical_audit_quiz_step_path(@vertical, step)
      assert_response :success
      assert_select "input[type=submit][value=Continue]"
      assert_select "a", text: "Skip", count: 1
      assert_select "a[href=?]", vertical_audit_quiz_step_path(@vertical, next_step), text: "Skip"
    end

    get vertical_audit_quiz_step_path(@vertical, "business")
    assert_select "input[type=submit][value=Continue]"
    assert_select "a", text: "Skip", count: 0

    get vertical_audit_quiz_step_path(@vertical, "contact")
    assert_select "input[type=submit][value='Get my guide']"
    assert_select "a", text: "Skip", count: 0
  end

  test "Skip advances without saving optional fields" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last

    get vertical_audit_quiz_step_path(@vertical, "website")
    get vertical_audit_quiz_step_path(@vertical, "social")

    assert_response :success
    assert_nil user.reload.homepage_url
    assert_select "h1", text: /Instagram and Google Maps/i
  end
end
