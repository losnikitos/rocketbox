# frozen_string_literal: true

require "test_helper"

class AuditQuizzesTest < ActionDispatch::IntegrationTest
  setup do
    @vertical = "barbershops"
    @previous_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    @original_send = WhatsappCloud.method(:send_text)
    WhatsappCloud.define_singleton_method(:send_text) { |**_| { "messages" => [ { "id" => "wamid.test" } ] } }
  end

  teardown do
    WhatsappCloud.define_singleton_method(:send_text, @original_send)
    Rails.cache = @previous_cache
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

  test "email step issues OTP and shows code entry" do
    get vertical_audit_quiz_path(@vertical)

    patch vertical_audit_quiz_step_path(@vertical, "email"), params: {
      audit: { email: "owner@fadehouse.test" }
    }
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "email_otp")

    get vertical_audit_quiz_step_path(@vertical, "email_otp")
    assert_response :success
    assert_select "input[name='audit[otp]']"
    assert_match(/owner@fadehouse\.test/i, response.body)
    assert_select "input[type=submit][value=Verify]"
  end

  test "full contact OTP flow submits audit with Get my guide consent copy" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last
    user.update!(business_name: "Fade House")

    patch vertical_audit_quiz_step_path(@vertical, "email"), params: {
      audit: { email: "owner@fadehouse.test" }
    }
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "email_otp")

    email_challenge = read_email_otp!("owner@fadehouse.test")
    patch vertical_audit_quiz_step_path(@vertical, "email_otp"), params: {
      audit: { otp: email_challenge }
    }
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "phone")
    assert_equal "owner@fadehouse.test", user.reload.email
    assert user.verified?

    get vertical_audit_quiz_step_path(@vertical, "phone")
    assert_response :success
    assert_select "input[name='audit[phone]']"
    assert_no_match(/Connect WhatsApp/i, response.body)

    patch vertical_audit_quiz_step_path(@vertical, "phone"), params: {
      audit: { phone: "07700900123" }
    }
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "phone_otp")

    get vertical_audit_quiz_step_path(@vertical, "phone_otp")
    assert_response :success
    assert_select "input[name='audit[marketing_consent]']", count: 0
    assert_select "input[type=checkbox]", count: 0
    assert_select "input[type=submit][value='Get my guide']"
    assert_match(/By clicking Get my guide you agree to receive email and WhatsApp updates/i, response.body)

    phone_code = read_phone_otp!("447700900123")
    patch vertical_audit_quiz_step_path(@vertical, "phone_otp"), params: {
      audit: { otp: phone_code }
    }
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "phone_otp")
    follow_redirect!

    audit = user.open_business_audit.reload
    assert_equal "awaiting_admin", audit.status
    assert_not_nil audit.submitted_at
    assert_equal "447700900123", user.reload.whatsapp_phone
    assert_select "h1", text: /preparing your audit/i
    assert_select "a[href='#{app_path}']"

    get app_path
    assert_response :redirect
    follow_redirect!
    assert_response :success
  end

  test "email OTP rejects bad code" do
    get vertical_audit_quiz_path(@vertical)

    patch vertical_audit_quiz_step_path(@vertical, "email"), params: {
      audit: { email: "owner@fadehouse.test" }
    }
    patch vertical_audit_quiz_step_path(@vertical, "email_otp"), params: {
      audit: { otp: "000000" }
    }

    assert_response :unprocessable_entity
    assert_nil User.order(:id).last.reload.email
  end

  test "phone OTP rejects bad code and does not submit" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last
    user.update!(email: "owner@fadehouse.test", verified: true)

    patch vertical_audit_quiz_step_path(@vertical, "phone"), params: {
      audit: { phone: "+44 7700 900123" }
    }
    patch vertical_audit_quiz_step_path(@vertical, "phone_otp"), params: {
      audit: { otp: "000000" }
    }

    assert_response :unprocessable_entity
    assert_nil user.reload.whatsapp_phone
    assert_equal "intake", user.open_business_audit.reload.status
  end

  test "submit without verified phone stays in intake" do
    get vertical_audit_quiz_path(@vertical)
    user = User.order(:id).last
    user.update!(email: "owner@fadehouse.test", verified: true)

    get vertical_audit_quiz_step_path(@vertical, "phone_otp")
    assert_redirected_to vertical_audit_quiz_step_path(@vertical, "phone")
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

  test "skippable steps show Skip beside Continue; required steps do not" do
    get vertical_audit_quiz_path(@vertical)

    {
      "website" => "social",
      "social" => "photos",
      "photos" => "wishes",
      "wishes" => "email"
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

    get vertical_audit_quiz_step_path(@vertical, "email")
    assert_select "input[type=submit][value=Continue]"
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

  private

    # LoginChallenge stores only a digest; re-issue into a fresh cache for a known code
    # after the controller already issued (and throttled). Bypass throttle by writing directly.
    def read_email_otp!(email)
      code = "123456"
      Rails.cache.write(
        "login_otp:#{email}",
        { digest: BCrypt::Password.create(code).to_s, attempts: 0 },
        expires_in: LoginChallenge::EXPIRES_IN
      )
      code
    end

    def read_phone_otp!(phone)
      code = "654321"
      Rails.cache.write(
        "phone_otp:#{phone}",
        { digest: BCrypt::Password.create(code).to_s, attempts: 0 },
        expires_in: PhoneChallenge::EXPIRES_IN
      )
      code
    end
end
