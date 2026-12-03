# frozen_string_literal: true

class BusinessAuditMailer < ApplicationMailer
  def submitted
    @audit = params[:audit]
    @user = @audit.user
    @guide_request_url = guide_request_url(@audit, vertical: @audit.vertical_slug)

    mail(
      to: params[:to],
      subject: "New business audit: #{@user.account_label}"
    )
  end
end
