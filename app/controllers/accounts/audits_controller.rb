# frozen_string_literal: true

module Accounts
  # Customer Business Audit surface at /app/audit (preparing spinner → teaser/full).
  # Admin enrich lives under /internal/guide_requests — not here.
  class AuditsController < ApplicationController
    layout "app"

    before_action :set_audit

    def show
    end

    private

      def set_audit
        @audit = Current.account.open_business_audit
        @audit ||= Current.account.business_audits.order(created_at: :desc).first
        @audit ||= BusinessAudit.ensure_for!(Current.account) if Current.account.audit?
        return if @audit

        redirect_to recent_path, alert: "No business audit for this account."
      end
  end
end
