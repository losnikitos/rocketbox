# frozen_string_literal: true

# Rule #148 is a checklist, not a before/after. Attach a one-page PDF built from
# the rule body and drop the clipboard image pair (example 56) when it is still
# on this rule. Also clear the image prompt that asked for that pair.
class AttachGuideRule148ChecklistPdf < ActiveRecord::Migration[8.1]
  RULE_NUMBER = 148
  EXAMPLE_ID = 56
  DOCUMENT_TITLE = "Before the first client"
  FILENAME = "Before the first client.pdf"
  CLIPBOARD_PROMPT = "Black clipboard on a wood counter."

  def up
    rule = barbershop_rule
    return unless rule

    unless rule.pdf.attached?
      bytes = GuideChecklistPdf.render(rule, document_title: DOCUMENT_TITLE)
      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new(bytes),
        filename: FILENAME,
        content_type: "application/pdf"
      )
      ActiveStorage::Attachment.create!(name: "pdf", record: rule, blob: blob)
    end

    if rule.prompt.to_s.start_with?(CLIPBOARD_PROMPT)
      rule.update_columns(prompt: "", updated_at: Time.current)
    end

    example = GuideRuleExample.find_by(id: EXAMPLE_ID)
    if example && example.guide_rule_id != rule.id
      raise "Guide rule example #{EXAMPLE_ID} belongs to rule #{example.guide_rule_id}, not #{rule.id}"
    end

    example&.destroy!
  end

  def down
    rule = barbershop_rule
    return unless rule&.pdf&.attached?
    return unless rule.pdf.filename.to_s == FILENAME

    rule.pdf.purge
  end

  private

    def barbershop_rule
      Guide.find_by(slug: "barbershop")&.rules&.find_by(number: RULE_NUMBER)
    end
end
