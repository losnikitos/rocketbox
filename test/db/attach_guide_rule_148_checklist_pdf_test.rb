# frozen_string_literal: true

require "test_helper"
require Rails.root.join("db/data/20261207170000_attach_guide_rule_148_checklist_pdf")

class AttachGuideRule148ChecklistPdfTest < ActiveSupport::TestCase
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
  CLIPBOARD = "Black clipboard on a wood counter. Empty boxes, then ticked boxes."

  setup do
    @migration = AttachGuideRule148ChecklistPdf.new
    @chapter = guide_chapters(:interior_and_exterior)
  end

  test "attaches the checklist, clears the clipboard prompt, and deletes example 56" do
    rule = @chapter.rules.create!(
      number: 148,
      title: "Fit the shop before anyone pays",
      body: "See [uniform](rule:11).",
      prompt: CLIPBOARD,
      position: 50
    )
    rule.update_column(:body, BODY)
    example = rule.examples.create!(
      before_description: "Empty boxes",
      after_description: "Ticked boxes",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )
    GuideRuleExample.where(id: example.id).update_all(id: 56)

    @migration.up

    rule.reload
    assert rule.pdf.attached?
    assert_equal "Before the first client.pdf", rule.pdf.filename.to_s
    assert_equal "application/pdf", rule.pdf.content_type
    assert_includes rule.pdf.download, "Sharps bin is in place"
    assert_equal "", rule.prompt
    assert_nil GuideRuleExample.find_by(id: 56)

    @migration.up
    assert_equal 1, ActiveStorage::Attachment.where(record: rule, name: "pdf").count
  end

  test "leaves a different image prompt alone" do
    rule = @chapter.rules.create!(
      number: 148,
      title: "Fit the shop before anyone pays",
      body: "See [uniform](rule:11).",
      prompt: "A different prompt.",
      position: 51
    )
    rule.update_column(:body, BODY)

    @migration.up

    assert_equal "A different prompt.", rule.reload.prompt
  end

  test "does not delete example 56 when it belongs to another rule" do
    @chapter.rules.create!(
      number: 148,
      title: "Fit the shop before anyone pays",
      body: "See [uniform](rule:11).",
      position: 52
    ).update_column(:body, BODY)
    example = guide_rules(:uniform).examples.create!(
      before_description: "A",
      after_description: "B",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )
    GuideRuleExample.where(id: example.id).update_all(id: 56)

    error = assert_raises(RuntimeError) { @migration.up }
    assert_match(/belongs to rule/, error.message)
    assert GuideRuleExample.find_by(id: 56)
  end
end
