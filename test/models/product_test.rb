# frozen_string_literal: true

require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "keys are audit and smm" do
    assert_equal %w[audit smm], Product.keys
    assert Product.audit?("audit")
    assert Product.smm?(:smm)
    assert_not Product.audit?("smm")
  end
end
