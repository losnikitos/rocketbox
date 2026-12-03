# frozen_string_literal: true

require "test_helper"

class GuideRuleTest < ActiveSupport::TestCase
  setup do
    @rule = guide_rules(:facade)
  end

  test "dimensions are optional and blank by default" do
    assert_nil @rule.priority
    assert_nil @rule.money_cost
    assert_nil @rule.time_cost
    assert_not @rule.dimensions?
  end

  test "accepts priority money_cost and time_cost in 1..3" do
    @rule.update!(priority: 2, money_cost: 1, time_cost: 3)

    assert @rule.dimensions?
    assert_equal 2, @rule.priority
    assert_equal 1, @rule.money_cost
    assert_equal 3, @rule.time_cost
  end

  test "rejects dimensions outside 1..3" do
    @rule.priority = 0
    assert_not @rule.valid?
    assert_includes @rule.errors[:priority], "is not included in the list"

    @rule.priority = 4
    assert_not @rule.valid?

    @rule.priority = nil
    @rule.money_cost = -1
    assert_not @rule.valid?
  end

  test "can clear dimensions back to nil" do
    @rule.update!(priority: 1, money_cost: 2, time_cost: 3)
    @rule.update!(priority: nil, money_cost: nil, time_cost: nil)

    assert_not @rule.dimensions?
  end
end
