# frozen_string_literal: true

module Accounts
  # Account-scoped checklist for BusinessAudit intake (not SMM /app/onboarding).
  class AuditInputsController < ApplicationController
    layout "app"

    before_action :set_audit
    before_action :require_admin!, only: :ready

    PROFILE_FIELDS = %i[
      business_name business_description homepage_url address business_hours brand_voice name
    ].freeze

    def show
      load_checklist
    end

    def update
      unless can_edit_inputs?
        return redirect_to audit_inputs_path, alert: "Inputs are locked after generation starts."
      end

      ApplicationRecord.transaction do
        @audit.update!(audit_params) if audit_params.present?
        Current.account.update!(profile_params) if profile_params.present?
      end

      redirect_to audit_inputs_path, notice: "Audit inputs saved."
    rescue ActiveRecord::RecordInvalid => e
      load_checklist
      flash.now[:alert] = e.record.errors.full_messages.to_sentence
      render :show, status: :unprocessable_entity
    end

    def ready
      @audit.inputs_ready!
      redirect_to audit_inputs_path, notice: "Inputs marked ready — generation queued."
    rescue ArgumentError => e
      redirect_to audit_inputs_path, alert: e.message
    end

    private

      def set_audit
        @audit = Current.account.open_business_audit
        @audit ||= BusinessAudit.ensure_for!(Current.account) if Current.account.audit?
        return if @audit

        redirect_to recent_path, alert: "No business audit for this account."
      end

      def require_admin!
        return if Current.user&.admin?

        redirect_to audit_inputs_path, alert: "Only admins can mark inputs ready."
      end

      def can_edit_inputs?
        Current.user&.admin? || @audit.intake? || @audit.awaiting_admin?
      end
      helper_method :can_edit_inputs?

      def admin_viewer?
        Current.user&.admin?
      end
      helper_method :admin_viewer?

      def audit_params
        permitted = [ :wishes ]
        permitted << :notes if admin_viewer?
        params.fetch(:business_audit, {}).permit(*permitted)
      end

      def profile_params
        return {} unless can_edit_inputs?

        params.fetch(:user, {}).permit(*PROFILE_FIELDS)
      end

      def load_checklist
        user = Current.account
        inbox = Folder.inbox
        media_scope = user.library_media.joins(:folder).where(folders: { parent_id: inbox.id })
        @media_by_slug = media_scope.with_attached_file.includes(:folder).order(created_at: :desc).group_by { |m| m.folder.slug }
        @logo_media = user.logo_media
        @links = user.links.includes(:crawls).order(created_at: :desc)
      end
  end
end
