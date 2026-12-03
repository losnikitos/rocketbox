# frozen_string_literal: true

# Multi-step web intake for Product = audit. Writes User fields + inbox media, then submits BusinessAudit.
class AuditQuizzesController < ApplicationController
  include AuthFlow

  STEPS = %w[business website social photos wishes contact].freeze

  skip_before_action :authenticate

  before_action :set_vertical
  before_action :ensure_intake!
  before_action :set_step, only: %i[show update]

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

  def submit
    return redirect_to_status unless @audit.intake?

    unless marketing_consent_checked?
      @step = "contact"
      flash.now[:alert] = "Please confirm you agree to receive updates about your audit."
      return render_step(status: :unprocessable_entity)
    end

    unless save_contact_fields
      @step = "contact"
      flash.now[:alert] = @error
      return render_step(status: :unprocessable_entity)
    end

    unless @audit.ready_to_submit?
      @step = "contact"
      flash.now[:alert] = submit_gate_message
      return render_step(status: :unprocessable_entity)
    end

    @audit.submit!
    redirect_to vertical_audit_quiz_step_path(@vertical, "contact"), notice: "Thanks — we’re preparing your audit."
  end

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

    def render_step(**options)
      render template: "audit_quizzes/steps/#{@step}", **options
    end

    def next_step_path
      index = STEPS.index(@step) || 0
      next_step = STEPS[index + 1] || STEPS.last
      vertical_audit_quiz_step_path(@vertical, next_step)
    end

    def redirect_to_status
      redirect_to vertical_audit_quiz_step_path(@vertical, "contact")
    end

    def save_step
      case @step
      when "business" then save_business
      when "website" then save_website
      when "social" then save_social
      when "photos" then save_photos
      when "wishes" then save_wishes
      when "contact" then save_contact_fields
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

    def save_contact_fields
      email = LoginChallenge.normalize(params.dig(:audit, :email))
      phone = params.dig(:audit, :phone).to_s

      if email.blank? || email !~ URI::MailTo::EMAIL_REGEXP
        @error = "Enter a valid email."
        return false
      end

      digits = phone.gsub(/\D/, "")
      if digits.blank?
        @error = "Enter a phone number we can reach you on WhatsApp."
        return false
      end

      existing = User.find_by(email:)
      if existing && existing != @user
        @error = "That email already has an account. Sign in first, then continue the quiz."
        return false
      end

      owner = User.find_by(whatsapp_phone: digits)
      if owner && owner != @user
        @error = "That phone number is already linked to another account."
        return false
      end

      @user.update!(email:, whatsapp_phone: digits, phone: digits.presence || @user.phone)
      true
    rescue ActiveRecord::RecordInvalid => e
      @error = e.record.errors.full_messages.to_sentence
      false
    end

    def marketing_consent_checked?
      ActiveModel::Type::Boolean.new.cast(params.dig(:audit, :marketing_consent))
    end

    def submit_gate_message
      missing = []
      missing << "email" if @user.email.blank?
      missing << "phone" if @user.whatsapp_phone.blank?
      "Add your #{missing.to_sentence} before submitting."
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
