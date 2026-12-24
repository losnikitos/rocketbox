# frozen_string_literal: true

# Print helpers for the public textbook PDF of a guide.
module GuidePdfHelper
  HANDLE = "@rocketbox"

  def pdf_image_data_uri(attachment)
    return unless attachment&.attached?

    bytes, type = pdf_image_bytes(attachment)
    return if bytes.blank?

    "data:#{type};base64,#{Base64.strict_encode64(bytes)}"
  rescue StandardError
    nil
  end

  def pdf_rule_notes(rule)
    notes = []
    notes << [ "Priority", "#{rule.priority} of 3" ] if rule.priority.present?
    notes << [ "Cost", "#{rule.money_cost} of 3" ] if rule.money_cost.present?
    notes << [ "Time", "#{rule.time_cost} of 3" ] if rule.time_cost.present?
    notes << [ "Checklist", rule.pdf.filename.base ] if rule.pdf.attached?
    notes
  end

  private

    def pdf_image_bytes(attachment)
      processed = attachment.variant(:thumb).processed
      [ processed.download, processed.content_type.presence || attachment.blob.content_type.presence || "image/jpeg" ]
    rescue StandardError
      [ attachment.download, attachment.blob.content_type.presence || "image/jpeg" ]
    end
end
