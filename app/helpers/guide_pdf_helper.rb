# frozen_string_literal: true

# Print helpers for the public textbook PDF of a guide.
module GuidePdfHelper
  HANDLE = "@rocketbox"

  def pdf_highlight_lede(text)
    plain = text.to_s.strip
    return "".html_safe if plain.blank?

    phrase, rest = highlight_phrase(plain)
    if rest.present?
      safe_join([ tag.mark(phrase), rest ])
    else
      tag.mark(phrase)
    end
  end

  def pdf_rule_body(rule, guide:)
    html = render_guide_markdown(rule.body, guide: guide)
    pdf_highlight_html(html)
  end

  def pdf_callout_body(callout)
    pdf_highlight_html(render_markdown(callout.body))
  end

  # Yellow-highlight markdown strong/em and a short first sentence.
  def pdf_highlight_html(html)
    fragment = Nokogiri::HTML::DocumentFragment.parse(html.to_s)
    fragment.css("strong, b").each { |node| node.name = "mark" }
    highlight_first_sentence_node(fragment.at_css("p"))
    fragment.to_html.html_safe
  end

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

    def split_first_sentence(text)
      if (match = text.match(/\A(.+?[.!?])(?:\s+|$)(.*)\z/m))
        [ match[1], match[2].to_s.strip ]
      else
        [ text, "" ]
      end
    end

    def highlight_first_sentence_node(node)
      return unless node
      return if node.at_css("mark")
      return unless node.children.all?(&:text?)

      text = node.text.to_s
      stripped = text.strip
      phrase, = highlight_phrase(stripped)
      return if phrase.blank?
      return unless stripped.start_with?(phrase)

      node.inner_html = text.sub(stripped, "<mark>#{ERB::Util.html_escape(phrase)}</mark>#{ERB::Util.html_escape(stripped.delete_prefix(phrase))}")
    end

    def highlight_phrase(text)
      sentence, = split_first_sentence(text)
      phrase = sentence
      if phrase.length > 64
        clause = phrase.split(/[;,:—–]/, 2).first.to_s.strip
        phrase = clause if clause.length.between?(12, 64)
      end
      if phrase.length > 64
        words = phrase.split
        phrase = words.first([ words.size, 8 ].min).join(" ")
      end
      [ phrase, text.delete_prefix(phrase).to_s ]
    end
end
