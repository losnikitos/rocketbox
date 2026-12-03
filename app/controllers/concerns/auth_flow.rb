# frozen_string_literal: true

module AuthFlow
  extend ActiveSupport::Concern

  private

    def issue_email_otp!(email)
      challenge = LoginChallenge.issue_and_deliver!(email)
      return challenge if challenge == :throttled

      session[:otp_preview] = challenge[:code] if Rails.env.development?
      challenge
    end

    def issue_whatsapp_otp!(phone)
      challenge = PhoneChallenge.issue_and_deliver!(phone)
      return challenge if challenge == :throttled || challenge == :invalid

      session[:phone_otp_preview] = challenge[:code] if Rails.env.development?
      challenge
    end

    def otp_preview_code
      session[:otp_preview] if Rails.env.development?
    end

    def phone_otp_preview_code
      session[:phone_otp_preview] if Rails.env.development?
    end

    def start_session!(user)
      session_record = user.sessions.create!
      cookies.signed.permanent[:session_token] = { value: session_record.id, httponly: true }
      Current.session = session_record
    end

    def clear_otp_preview!
      session.delete(:otp_preview)
      session.delete(:phone_otp_preview)
    end

    # Resume an in-progress Studio MCP OAuth authorize after sign-in.
    def after_sign_in_path
      path = session.delete(:mcp_oauth_return)
      return path if path.to_s.start_with?("/oauth/authorize")

      app_path
    end
end
