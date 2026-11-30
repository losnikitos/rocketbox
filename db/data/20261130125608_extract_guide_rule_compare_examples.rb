# frozen_string_literal: true

# Pull :::compare markdown out of GuideRule#body into GuideRuleExample rows (Active Storage images).
# Prefer reshape over dual-path: after this, guide views no longer parse :::compare.
class ExtractGuideRuleCompareExamples < ActiveRecord::Migration[8.1]
  COMPARE_BLOCK = /:::compare\n(.*?):::/m

  def up
    GuideRule.find_each do |rule|
      body = rule.body.to_s
      next unless body.match?(COMPARE_BLOCK)

      blocks = body.scan(COMPARE_BLOCK).flatten
      prose = body.gsub(COMPARE_BLOCK, "").gsub(/\n{3,}/, "\n\n").strip

      blocks.each_with_index do |block, index|
        attrs = parse_compare_attrs(block)
        rule.examples.create!(
          before_description: attrs["dont_label"].to_s,
          after_description: attrs["do_label"].to_s,
          position: index + 1,
          before_image: attachment_hash(attrs["dont"]),
          after_image: attachment_hash(attrs["do"])
        )
      end

      rule.update!(body: prose)
    end
  end

  def down
    GuideRule.includes(examples: { before_image_attachment: :blob, after_image_attachment: :blob }).find_each do |rule|
      next if rule.examples.empty?

      chunks = rule.examples.ordered.map { |example| compare_markdown_for(example) }
      body = [ rule.body.to_s.strip, *chunks ].reject(&:blank?).join("\n\n")
      rule.update!(body: body)
      rule.examples.destroy_all
    end
  end

  private

  def parse_compare_attrs(body)
    body.lines.filter_map { |line|
      key, value = line.strip.split(":", 2)
      [ key, value.strip ] if key.present? && value
    }.to_h
  end

  def attachment_hash(src)
    path = public_path_for(src)
    raise "Missing guide compare image: #{src.inspect}" unless path&.file?

    { io: path.open, filename: path.basename.to_s, content_type: Marcel::MimeType.for(path) }
  end

  def public_path_for(src)
    return if src.blank?

    relative = src.to_s.delete_prefix("/")
    candidate = Rails.root.join("public", relative)
    candidate if candidate.to_s.start_with?(Rails.root.join("public").to_s)
  end

  def compare_markdown_for(example)
    before_src = public_url_guess(example.before_image)
    after_src = public_url_guess(example.after_image)
    <<~MD.strip
      :::compare
      do: #{after_src}
      dont: #{before_src}
      do_label: #{example.after_description}
      dont_label: #{example.before_description}
      :::
    MD
  end

  def public_url_guess(attachment)
    return "" unless attachment.attached?

    "/guides/#{attachment.filename}"
  end
end
