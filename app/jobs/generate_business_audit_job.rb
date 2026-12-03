# frozen_string_literal: true

# M5 will pick GuideRules and build before/after examples.
# M4 only needs the enqueue hook after inputs_ready!.
class GenerateBusinessAuditJob < ApplicationJob
  queue_as :default

  def perform(business_audit_id)
    audit = BusinessAudit.find_by(id: business_audit_id)
    return unless audit&.generating?

    Rails.logger.info("[GenerateBusinessAuditJob] stub — audit=#{audit.id} user=#{audit.user_id}")
  end
end
