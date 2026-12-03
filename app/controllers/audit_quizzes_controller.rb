# frozen_string_literal: true

# Multi-step web intake for Product = audit. Writes User fields + inbox media, then
# verifies email + WhatsApp phone via OTP and submits BusinessAudit.
class AuditQuizzesController < ApplicationController
  include AuthFlow

  STEPS = %w[business website social photos wishes email email_otp phone phone_otp].freeze
  SUBMIT_LABEL = "Get my guide"

  skip_before_action :authenticate

  before_action :set_vertical
  before_action :ensure_intake!
  before_action :set_step, only: %i[show update]
  before_action :gate_verification_steps!, only: %i[show update]

  def show
    if !@audit.intake?
      return render :submitted
    end

    render_step
  end

  def update
    return redirect_to_status unless @audit.intake?

    if save_step
      redirect_to next_step_path
    else
      flash.now[:alert] = @error.presence || "Couldn’t save that step."
      render_step(status: :unprocessable_entity)
    end
  end

  helper_method :next_step_path, :submit_label

  private

    def set_vertical
      slug = params[:vertical].to_s
      return head :not_found unless BusinessAudit::VERTICAL_SLUGS.include?(slug)

      @vertical = Vertical.find(slug)
    end

    def allow_public_access?
      true
    end

    def ensure_intake!
      ensure_signed_in_audit_user!
      @user = Current.user
      @user.update!(product_intent: Product::AUDIT) unless @user.audit?
      @audit = BusinessAudit.ensure_for!(@user, vertical_slug: @vertical.slug)
    end

    def ensure_signed_in_audit_user!
      return if Current.user

      user = User.create!(product_intent: Product::AUDIT)
      start_session!(user)
    end

    def set_step
      @step = params[:step].presence || STEPS.first
      return if STEPS.include?(@step)

      redirect_to vertical_audit_quiz_step_path(@vertical, STEPS.first)
    end

    def gate_verification_steps!
      return unless @audit.intake?
      return if performed?

      case @step
      when "email_otp"
        return if session[:audit_email].present?

        redirect_to vertical_audit_quiz_step_path(@vertical, "email")
      when "phone"
        return if @user.email.present?

        redirect_to vertical_audit_quiz_step_path(@vertical, "email")
      when "phone_otp"
        return if session[:audit_phone].present?

        redirect_to vertical_audit_quiz_step_path(@vertical, "phone")
      end
    end

    def render_step(**options)
      @otp_code = otp_preview_code if @step == "email_otp"
      @otp_code = phone_otp_preview_code if @step == "phone_otp"
      @pending_email = pending_email if @step == "email_otp"
      @pending_phone = pending_phone if @step == "phone_otp"
      render template: "audit_quizzes/steps/#{@step}", **options
    end

    def next_step_path
      index = STEPS.index(@step) || 0
      next_step = STEPS[index + 1] || STEPS.last
      vertical_audit_quiz_step_path(@vertical, next_step)
    end

    def redirect_to_status
      redirect_to vertical_audit_quiz_step_path(@vertical, "phone_otp")
    end

    def submit_label
      SUBMIT_LABEL
    end

    def save_step
      case @step
      when "business" then save_business
      when "website" then save_website
      when "social" then save_social
      when "photos" then save_photos
      when "wishes" then save_wishes
      when "email" then save_email
      when "email_otp" then verify_email_otp
      when "phone" then save_phone
      when "phone_otp" then verify_phone_otp_and_submit
      else false
      end
    end

    def save_business
      name = params.dig(:audit, :business_name).to_s.strip
      if name.blank?
        @error = "Enter your barbershop name."
        return false
      end

      @user.update!(business_name: name)
      true
    end

    def save_website
      url = normalize_url(params.dig(:audit, :homepage_url))
      @user.update!(homepage_url: url)
      upsert_link!(url) if url.present?
      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def save_social
      instagram = normalize_instagram(params.dig(:audit, :instagram_url))
      maps = normalize_url(params.dig(:audit, :maps_url))
      upsert_link!(instagram) if instagram.present?
      upsert_link!(maps) if maps.present?
      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def save_photos
      store_photo!(params.dig(:audit, :exterior), "exterior")
      store_photo!(params.dig(:audit, :interior), "interior")
      store_photo!(params.dig(:audit, :logo), "logo")
      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def save_wishes
      @audit.update!(wishes: params.dig(:audit, :wishes).to_s.strip.presence)
      true
    end

    def save_email
      email = LoginChallenge.normalize(params.dig(:audit, :email))

      if email.blank? || email !~ URI::MailTo::EMAIL_REGEXP
        @error = "Enter a valid email."
        return false
      end

      existing = User.find_by(email:)
      if existing && existing != @user
        @error = "That email already has an account. Sign in first, then continue the quiz."
        return false
      end

      challenge = issue_email_otp!(email)
      if challenge == :throttled
        @error = "Wait a minute before requesting another code."
        return false
      end

      session[:audit_email] = email
      true
    end

    def verify_email_otp
      email = pending_email
      if email.blank?
        @error = "Enter your email first."
        return false
      end

      unless LoginChallenge.verify_code!(email, params.dig(:audit, :otp))
        @error = "That code is invalid or expired."
        return false
      end

      existing = User.find_by(email:)
      if existing && existing != @user
        @error = "That email already has an account. Sign in first, then continue the quiz."
        return false
      end

      # email_changed? clears verified on update — set the address first, then mark verified.
      @user.update!(email:)
      @user.update!(verified: true)
      session.delete(:audit_email)
      clear_otp_preview!
      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def save_phone
      phone = PhoneChallenge.normalize(params.dig(:audit, :phone))

      unless PhoneChallenge.plausible?(phone)
        @error = "Enter a valid mobile number with country code."
        return false
      end

      existing = User.find_by(whatsapp_phone: phone)
      if existing && existing != @user
        @error = "That WhatsApp number is already linked to another account."
        return false
      end

      challenge = issue_whatsapp_otp!(phone)
      if challenge == :throttled
        @error = "Wait a minute before requesting another code."
        return false
      end
      if challenge == :invalid
        @error = "Enter a valid mobile number with country code."
        return false
      end

      session[:audit_phone] = phone
      true
    rescue WhatsappCloud::Error => e
      @error = "Couldn’t send a WhatsApp code right now. Try again in a moment."
      Rails.logger.warn("[AuditQuizzes] WhatsApp OTP failed: #{e.message}")
      false
    end

    def verify_phone_otp_and_submit
      phone = pending_phone
      if phone.blank?
        @error = "Enter your phone number first."
        return false
      end

      unless PhoneChallenge.verify_code!(phone, params.dig(:audit, :otp))
        @error = "That code is invalid or expired."
        return false
      end

      existing = User.find_by(whatsapp_phone: phone)
      if existing && existing != @user
        @error = "That WhatsApp number is already linked to another account."
        return false
      end

      # Submitting Get my guide is marketing consent (copy names the CTA; no checkbox param).
      @user.update!(whatsapp_phone: phone)
      session.delete(:audit_phone)
      clear_otp_preview!

      @audit = BusinessAudit.sync_intake!(@user) || @audit
      unless @audit.awaiting_admin?
        @error = submit_gate_message
        return false
      end

      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def pending_email
      session[:audit_email].presence
    end

    def pending_phone
      session[:audit_phone].presence
    end

    def submit_gate_message
      return "Verify your WhatsApp number before submitting." if @user.whatsapp_phone.blank?
      return "Add your email before submitting." if @user.email.blank?

      "Finish email and WhatsApp before submitting."
    end

    def store_photo!(upload, folder_slug)
      return if upload.blank? || !upload.respond_to?(:content_type)

      file = upload
      file = LibraryMedia.heic_as_jpeg(file) if file.original_filename.to_s.match?(/\.hei[cf]\z/i)
      kind = LibraryMedia.kind_for(file.content_type)
      return unless kind == "photo"

      folder = Folder.inbox.children.find_by!(slug: folder_slug)
      media = @user.library_media.create!(kind:, folder:)
      media.file.attach(file)
    end

    def upsert_link!(url)
      return if url.blank?

      link = @user.links.find_or_initialize_by(url:)
      link.source ||= "app"
      link.save!
    end

    def normalize_url(raw)
      value = raw.to_s.strip
      return if value.blank?
      return value if value.match?(%r{\Ahttps?://}i)

      "https://#{value}"
    end

    def normalize_instagram(raw)
      value = raw.to_s.strip
      return if value.blank?
      return normalize_url(value) if value.match?(%r{\Ahttps?://}i) || value.include?("instagram.com")

      handle = value.delete_prefix("@")
      "https://www.instagram.com/#{handle}"
    end
end
