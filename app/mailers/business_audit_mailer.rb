# frozen_string_literal: true

class BusinessAuditMailer < ApplicationMailer
  def submitted
    @audit = params[:audit]
    @user = @audit.user
    @inputs_url = audit_inputs_url(account: @user.id)

    mail(
      to: params[:to],
      subject: "New business audit: #{@user.account_label}"
    )
  end
end
