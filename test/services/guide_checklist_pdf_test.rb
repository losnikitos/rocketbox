# frozen_string_literal: true

require "test_helper"

class GuideChecklistPdfTest < ActiveSupport::TestCase
  BODY = <<~MD
    Do not take a paying client until these are true:

    - Menu shows [names](rule:83), [minutes](rule:145), and [the full price](rule:80)
    - One booking link is [live](rule:33)
    - Google hours match [the window](rule:93)
    - Till and receipts work [#50](rule:50), [#91](rule:91)
    - Sharps bin is in [place](rule:64)
    - Fire risk assessment is written. In England and Wales the responsible person — owner, employer, or occupier — has to do one and review it. Scotland and Northern Ireland follow their own fire pages.
    - Speakers and TV stay off until [the licences are in](rule:96)
    - Public liability is in force

    If someone on the floor is an employee, employers’ liability insurance is required before they start. The hire paperwork itself is [Staff](rule:124), not this chapter.
  MD

  setup do
    @rule = guide_rules(:facade)
    @rule.assign_attributes(number: 148, title: "Fit the shop before anyone pays", body: BODY)
  end

  test "renders one page from the rule body with link text and empty boxes" do
    pdf = GuideChecklistPdf.render(@rule, document_title: "Before the first client")

    assert_includes pdf, "%PDF-1.4"
    assert_includes pdf, "/Count 1"
    assert_includes pdf, "Before the first client"
    assert_includes pdf, "Fit the shop before anyone pays"
    assert_includes pdf, "Do not take a paying client until these are true:"
    assert_includes pdf, "Menu shows names, minutes, and the full price"
    assert_includes pdf, "Sharps bin is in place"
    assert_includes pdf, "Public liability is in force"
    assert_includes pdf, "Fire risk assessment is written"
    assert_includes pdf, "employers"
    assert_includes pdf, "Rule #148"
    assert_includes pdf, " re S"
  end

  test "expands a bare rule-number link to the rule title" do
    @rule.body = <<~MD
      Do this before you open:

      - Till and receipts work [#11](rule:11)
    MD

    pdf = GuideChecklistPdf.render(@rule, document_title: "Checklist")

    assert_includes pdf, "Till and receipts work #11 Wear a neat uniform"
  end

  test "rejects a body that is not a checklist" do
    @rule.body = "Just a paragraph."

    error = assert_raises(ArgumentError) { GuideChecklistPdf.render(@rule, document_title: "Checklist") }
    assert_match(/bullet list/, error.message)
  end
end
