# frozen_string_literal: true

# Picks GuideRules, attaches befores, enqueues after-image jobs, moves audit to review.
class GenerateBusinessAuditJob < ApplicationJob
  queue_as :default

  def perform(business_audit_id)
    audit = BusinessAudit.find_by(id: business_audit_id)
    return unless audit&.generating?

    GenerateBusinessAudit.call(audit)
  rescue GenerateBusinessAudit::Error => e
    Rails.logger.error("[GenerateBusinessAuditJob] audit=#{business_audit_id} #{e.message}")
  end
end
