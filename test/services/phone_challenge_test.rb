# frozen_string_literal: true

require "test_helper"

class PhoneChallengeTest < ActiveSupport::TestCase
  setup do
    @previous_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    @phone = "447700900123"
    @original_send = WhatsappCloud.method(:send_text)
  end

  teardown do
    WhatsappCloud.define_singleton_method(:send_text, @original_send)
    Rails.cache = @previous_cache
  end

  test "normalize strips non-digits and maps UK leading 0" do
    assert_equal "447700900123", PhoneChallenge.normalize("+44 7700 900123")
    assert_equal "447700900123", PhoneChallenge.normalize("07700900123")
    assert_nil PhoneChallenge.normalize("  ")
  end

  test "issue returns code then verify_code consumes it" do
    challenge = PhoneChallenge.issue!(@phone)
    assert_match(/\A\d{6}\z/, challenge[:code])

    assert PhoneChallenge.verify_code!(@phone, challenge[:code])
    assert_not PhoneChallenge.verify_code!(@phone, challenge[:code])
  end

  test "throttles resend within window" do
    assert PhoneChallenge.issue!(@phone).is_a?(Hash)
    assert_equal :throttled, PhoneChallenge.issue!(@phone)
  end

  test "rejects bad code" do
    PhoneChallenge.issue!(@phone)
    assert_not PhoneChallenge.verify_code!(@phone, "000000")
  end

  test "issue_and_deliver sends WhatsApp text with the code" do
    sent = []
    WhatsappCloud.define_singleton_method(:send_text) { |**args| sent << args }

    challenge = PhoneChallenge.issue_and_deliver!(@phone)

    assert_equal 1, sent.size
    assert_equal @phone, sent.first[:to]
    assert_includes sent.first[:body], challenge[:code]
  end
end
