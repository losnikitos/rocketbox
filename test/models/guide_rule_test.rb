# frozen_string_literal: true

require "test_helper"

class GuideRuleTest < ActiveSupport::TestCase
  setup do
    @rule = guide_rules(:facade)
    @uniform = guide_rules(:uniform)
  end

  test "dimensions are optional and blank by default" do
    assert_nil @rule.priority
    assert_nil @rule.money_cost
    assert_nil @rule.time_cost
    assert_not @rule.dimensions?
    assert_not @rule.cost_or_time?
  end

  test "accepts priority money_cost and time_cost in 1..3" do
    @rule.update!(priority: 2, money_cost: 1, time_cost: 3)

    assert @rule.dimensions?
    assert @rule.cost_or_time?
    assert_equal 2, @rule.priority
    assert_equal 1, @rule.money_cost
    assert_equal 3, @rule.time_cost
  end

  test "cost_or_time? is true when only money or time is set" do
    @rule.update!(priority: 1, money_cost: nil, time_cost: nil)
    assert @rule.dimensions?
    assert_not @rule.cost_or_time?

    @rule.update!(priority: nil, money_cost: 2, time_cost: nil)
    assert @rule.cost_or_time?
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

  test "friendly slug follows the title and scopes to the guide" do
    assert_equal "keep-the-facade-clear", @rule.slug
    assert_equal "rule-keep-the-facade-clear", @rule.fragment
    assert_equal "rule-10", @rule.number_fragment
    assert_equal @rule, @rule.guide.rules.friendly.find(@rule.slug)
  end

  test "accepts rule: links to rules in the same guide" do
    @rule.body = "See [uniform](rule:#{@uniform.number}) and [again](rule:#{@uniform.slug})."
    assert @rule.valid?
  end

  test "accepts a PDF checklist and rejects other files" do
    @rule.pdf.attach(io: StringIO.new(pdf_bytes), filename: "Before the first client.pdf", content_type: "application/pdf")

    assert_predicate @rule, :valid?
    assert @rule.pdf.attached?
    assert_equal "application/pdf", @rule.pdf.content_type

    @rule.pdf.attach(io: file_fixture("logo.png").open, filename: "notes.pdf", content_type: "application/pdf")

    assert_not @rule.valid?
    assert_includes @rule.errors[:pdf], "must be a PDF"
  end

  test "remove_pdf detaches the checklist" do
    @rule.pdf.attach(io: StringIO.new(pdf_bytes), filename: "checklist.pdf", content_type: "application/pdf")
    @rule.update!(remove_pdf: true)

    assert_not @rule.pdf.attached?
  end

  test "rejects rule: links that do not resolve in the guide" do
    @rule.body = "Missing [ghost](rule:999)."
    assert_not @rule.valid?
    assert_includes @rule.errors[:body], "references unknown rule:999"
  end

  private

    def pdf_bytes
      <<~PDF.b
        %PDF-1.4
        1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj
        2 0 obj << /Type /Pages /Count 1 /Kids [3 0 R] >> endobj
        3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 200 200] >> endobj
        trailer << /Root 1 0 R >>
        %%EOF
      PDF
    end
end
