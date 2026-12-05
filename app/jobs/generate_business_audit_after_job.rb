# frozen_string_literal: true

# One image-model call per BusinessAuditExample. Failures stay on the example; audit review is not blocked.
class GenerateBusinessAuditAfterJob < ApplicationJob
  queue_as :default

  def perform(business_audit_example_id)
    example = BusinessAuditExample.find_by(id: business_audit_example_id)
    return unless example
    return if example.after_ready?

    GenerateBusinessAuditAfter.call(example)
  rescue GenerateBusinessAuditAfter::Error, RubyLLM::Error => e
    example&.update!(after_error: e.message)
    Rails.logger.error("[GenerateBusinessAuditAfterJob] example=#{business_audit_example_id} #{e.message}")
  end
end
