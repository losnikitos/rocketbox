# frozen_string_literal: true

# 6-digit OTP for WhatsApp phone verification (audit quiz). Mirror of LoginChallenge,
# delivered as a free-form WhatsApp text. Cold numbers outside Meta's 24h window need
# an approved authentication template later.
class PhoneChallenge
  SALT = "rocketbox/phone/v1"
  EXPIRES_IN = 15.minutes
  RESEND_AFTER = 60.seconds
  MAX_ATTEMPTS = 5
  CODE_LENGTH = 6

  class << self
    def issue!(phone)
      phone = normalize(phone)
      return :invalid if phone.blank?
      return :throttled if throttled?(phone)

      code = SecureRandom.random_number(10**CODE_LENGTH).to_s.rjust(CODE_LENGTH, "0")
      Rails.cache.write(
        otp_key(phone),
        { digest: BCrypt::Password.create(code).to_s, attempts: 0 },
        expires_in: EXPIRES_IN
      )
      Rails.cache.write(throttle_key(phone), true, expires_in: RESEND_AFTER)

      { phone:, code: }
    end

    def issue_and_deliver!(phone)
      challenge = issue!(phone)
      return challenge if challenge == :throttled || challenge == :invalid

      WhatsappCloud.send_text(
        phone_number_id: WhatsappCloud.phone_number_id,
        to: challenge[:phone],
        body: "Your Rocketbox code is #{challenge[:code]}. It expires in 15 minutes."
      )

      challenge
    end

    def verify_code!(phone, code)
      phone = normalize(phone)
      payload = Rails.cache.read(otp_key(phone))
      return false unless payload.is_a?(Hash)

      attempts = payload[:attempts].to_i + 1
      if attempts > MAX_ATTEMPTS
        Rails.cache.delete(otp_key(phone))
        return false
      end

      digest = payload[:digest]
      if digest.present? && BCrypt::Password.new(digest) == code.to_s
        consume!(phone)
        true
      else
        Rails.cache.write(
          otp_key(phone),
          payload.merge(attempts:),
          expires_in: EXPIRES_IN
        )
        false
      end
    rescue BCrypt::Errors::InvalidHash
      false
    end

    # Digits only, UK leading 0 → 44….
    def normalize(phone)
      digits = phone.to_s.gsub(/\D/, "")
      return if digits.blank?

      digits = "44#{digits.delete_prefix("0")}" if digits.start_with?("0")
      digits
    end

    def plausible?(phone)
      phone = normalize(phone)
      phone.present? && phone.match?(/\A\d{10,15}\z/)
    end

    private

      def consume!(phone)
        Rails.cache.delete(otp_key(phone))
      end

      def throttled?(phone)
        Rails.cache.exist?(throttle_key(phone))
      end

      def otp_key(phone)
        "phone_otp:#{phone}"
      end

      def throttle_key(phone)
        "phone_otp_throttle:#{phone}"
      end
  end
end
