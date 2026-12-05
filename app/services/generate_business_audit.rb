# frozen_string_literal: true

# M5 pipeline: one-shot rule selection → heuristic befores → enqueue after-image jobs → review.
class GenerateBusinessAudit
  Error = Class.new(StandardError)

  def self.call(audit, rule_selector: SelectBusinessAuditRules, before_selector: SelectBusinessAuditBefore) =
    new(audit, rule_selector:, before_selector:).call

  def initialize(audit, rule_selector: SelectBusinessAuditRules, before_selector: SelectBusinessAuditBefore)
    @audit = audit
    @rule_selector = rule_selector
    @before_selector = before_selector
  end

  def call
    raise Error, "Audit is not generating" unless @audit.generating?

    @audit.update!(generation_error: nil)
    clear_previous!

    selections = @rule_selector.call(@audit)
    raise Error, "No rules selected" if selections.blank?

    used_media_ids = []
    selections.each_with_index do |selection, index|
      audit_rule = @audit.audit_rules.create!(
        guide_rule: selection[:rule],
        position: index + 1
      )
      before = @before_selector.call(audit_rule, used_media_ids:)
      example = audit_rule.examples.create!(before_media: before, position: 1)
      used_media_ids << before.id
      GenerateBusinessAuditAfterJob.perform_later(example.id)
    end

    @audit.mark_review!
    @audit
  rescue SelectBusinessAuditRules::Error, SelectBusinessAuditBefore::Error, Error, ArgumentError => e
    record_error!(e.message)
    raise Error, e.message
  end

  private

    def clear_previous!
      @audit.audit_rules.destroy_all
    end

    def record_error!(message)
      @audit.update!(generation_error: message) if @audit.persisted?
    end
end
