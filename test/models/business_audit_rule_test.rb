# frozen_string_literal: true

require "test_helper"

class BusinessAuditRuleTest < ActiveSupport::TestCase
  test "belongs to audit and guide rule" do
    audit = business_audits(:lazaro_intake)
    rule = audit.audit_rules.create!(guide_rule: guide_rules(:facade), position: 1)

    assert_equal guide_rules(:facade), rule.guide_rule
    assert_equal "Keep the facade clear", rule.title
    assert_includes audit.audit_rules, rule
  end

  test "rejects duplicate guide rule on same audit" do
    audit = business_audits(:lazaro_intake)
    audit.audit_rules.create!(guide_rule: guide_rules(:facade), position: 1)
    duplicate = audit.audit_rules.new(guide_rule: guide_rules(:facade), position: 2)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:guide_rule_id], "has already been taken"
  end
end
