# frozen_string_literal: true

# One-page printable checklist from a guide rule whose body is a lead paragraph,
# a Markdown bullet list, and an optional closing note. The public guide does not
# call this — it downloads whatever PDF is attached to the rule. The rule 148
# data migration uses it to seed "Before the first client".
class GuideChecklistPdf
  PAGE_W = 595.28
  PAGE_H = 841.89
  MARGIN_X = 64

  INK = "0.055 0.055 0.059"
  MUTED = "0.290 0.290 0.322"
  LINE = "0.820 0.820 0.835"

  # Helvetica widths in 1000-em units. Unknown characters fall back to 500.
  WIDTHS = {
    " " => 278, "!" => 278, "\"" => 355, "#" => 556, "%" => 889, "&" => 667,
    "'" => 191, "(" => 333, ")" => 333, "," => 278, "-" => 333, "." => 278,
    "/" => 278, "0" => 556, "1" => 556, "2" => 556, "3" => 556, "4" => 556,
    "5" => 556, "6" => 556, "7" => 556, "8" => 556, "9" => 556, ":" => 278,
    ";" => 278, "?" => 556, "A" => 667, "B" => 667, "C" => 722, "D" => 722,
    "E" => 611, "F" => 556, "G" => 778, "H" => 722, "I" => 278, "J" => 500,
    "K" => 667, "L" => 556, "M" => 833, "N" => 722, "O" => 778, "P" => 667,
    "Q" => 778, "R" => 722, "S" => 667, "T" => 611, "U" => 722, "V" => 667,
    "W" => 944, "X" => 667, "Y" => 667, "Z" => 611, "a" => 556, "b" => 556,
    "c" => 500, "d" => 556, "e" => 556, "f" => 278, "g" => 556, "h" => 556,
    "i" => 222, "j" => 222, "k" => 500, "l" => 222, "m" => 833, "n" => 556,
    "o" => 556, "p" => 556, "q" => 556, "r" => 333, "s" => 500, "t" => 278,
    "u" => 556, "v" => 500, "w" => 722, "x" => 500, "y" => 500, "z" => 500
  }.freeze
  SPECIAL_WIDTHS = {
    "\u2014" => 1000, "\u2013" => 556, "\u2018" => 222, "\u2019" => 222,
    "\u201C" => 333, "\u201D" => 333, "\u00A0" => 278
  }.freeze

  def self.render(rule, document_title:)
    new(rule, document_title:).render
  end

  def initialize(rule, document_title:)
    @rule = rule
    @document_title = document_title.to_s.strip
    raise ArgumentError, "document_title required" if @document_title.blank?
  end

  def render
    lead, items, note = parse(@rule.body)
    ops = []
    ops << rect(0, PAGE_H - 3, PAGE_W, 3, INK)

    y = PAGE_H - 78
    ops << text(MARGIN_X, y, "BARBERSHOP GUIDE", font: :regular, size: 9, color: MUTED, tracking: 1.15)
    y -= 32
    ops << text(MARGIN_X, y, @document_title, font: :bold, size: 24, color: INK)
    y -= 22
    ops << text(MARGIN_X, y, @rule.title.to_s, font: :regular, size: 12, color: MUTED)
    y -= 36

    lead_lines = wrap(lead, 12.5, content_width)
    lead_lines.each do |line|
      ops << text(MARGIN_X, y, line, font: :regular, size: 12.5, color: INK)
      y -= 18
    end
    y -= 16

    items.each do |item|
      y = draw_item(ops, item, y)
      y -= 16
    end

    if note.present?
      y -= 6
      ops << hline(y + 8)
      y -= 8
      wrap(note, 10.5, content_width).each do |line|
        ops << text(MARGIN_X, y, line, font: :regular, size: 10.5, color: MUTED)
        y -= 15
      end
    end

    raise ArgumentError, "Checklist does not fit on one page" if y < 72

    ops << hline(48)
    ops << text(MARGIN_X, 32, @rule.label, font: :regular, size: 9, color: MUTED)
    guide_name = @rule.guide&.title.to_s
    if guide_name.present?
      label = "#{guide_name} guide"
      ops << text(PAGE_W - MARGIN_X - text_width(label, 9), 32, label, font: :regular, size: 9, color: MUTED)
    end

    build_pdf(ops.join("\n").b, title: @document_title)
  end

  private

    def parse(body)
      chunks = body.to_s.gsub("\r\n", "\n").strip.split(/\n\n+/)
      raise ArgumentError, "checklist body needs a lead and a bullet list" if chunks.size < 2

      lead = plain(chunks[0])
      items = chunks[1].lines.filter_map { |line|
        stripped = line.strip
        next unless stripped.match?(/\A[-*] /)

        plain(stripped.sub(/\A[-*] /, ""))
      }
      raise ArgumentError, "checklist body has no bullets" if items.empty?

      note = chunks[2..]&.map { |chunk| plain(chunk) }&.compact_blank&.join(" ")
      [ lead, items, note.presence ]
    end

    # Word labels stay as written ("the full price"). A label that is only "#50"
    # becomes "#50 Title", same as the guide page, so the sheet is usable alone.
    def plain(markdown)
      text = markdown.to_s.gsub(/\[([^\]]+)\]\(rule:([^)\s]+)\)/) do
        label = Regexp.last_match(1)
        target = Regexp.last_match(2)
        linked = resolve_rule(target)
        if linked && label.match?(/\A#\d+\z/)
          GuideRuleLinks.link_label(linked)
        else
          label
        end
      end
      text
        .gsub(/\[([^\]]+)\]\([^)]+\)/, '\1')
        .gsub(/[*_]{1,3}([^*_]+)[*_]{1,3}/, '\1')
        .gsub(/\s+/, " ")
        .strip
    end

    def resolve_rule(target)
      guide = @rule.guide if @rule.respond_to?(:guide)
      return unless guide.respond_to?(:rules)

      GuideRuleLinks.resolve(guide, target)
    end

    def draw_item(ops, item, y)
      box = 11
      text_x = MARGIN_X + box + 10
      lines = wrap(item, 12, content_width - box - 10)
      lines.each_with_index do |line, index|
        ops << checkbox(MARGIN_X, y, box) if index.zero?
        ops << text(text_x, y, line, font: :regular, size: 12, color: INK)
        y -= 17
      end
      y
    end

    def content_width
      PAGE_W - (MARGIN_X * 2)
    end

    def wrap(text, size, max_width)
      words = text.to_s.split(/\s+/)
      lines = []
      current = +""
      words.each do |word|
        candidate = current.empty? ? word : "#{current} #{word}"
        if text_width(candidate, size) <= max_width
          current = candidate
        else
          lines << current unless current.empty?
          current = word
        end
      end
      lines << current unless current.empty?
      lines.presence || [ "" ]
    end

    def text_width(text, size)
      text.each_char.sum { |char| WIDTHS[char] || SPECIAL_WIDTHS[char] || 500 } * size / 1000.0
    end

    def text(x, y, string, font:, size:, color:, tracking: 0)
      font_id = font == :bold ? "/F2" : "/F1"
      out = (+"").b
      out << "#{color} rg\nBT\n#{font_id} #{num(size)} Tf\n".b
      out << "#{num(tracking)} Tc\n".b if tracking.nonzero?
      out << "1 0 0 1 #{num(x)} #{num(y)} Tm\n".b
      out << paren(string)
      out << " Tj\n".b
      out << "0 Tc\n".b if tracking.nonzero?
      out << "ET".b
      out
    end

    def checkbox(x, y, size)
      "#{INK} RG\n1 w\n#{num(x)} #{num(y - 1)} #{num(size)} #{num(size)} re S".b
    end

    def hline(y)
      "#{LINE} RG\n0.8 w\n#{num(MARGIN_X)} #{num(y)} m #{num(PAGE_W - MARGIN_X)} #{num(y)} l S".b
    end

    def rect(x, y, w, h, color)
      "#{color} rg\n#{num(x)} #{num(y)} #{num(w)} #{num(h)} re f".b
    end

    def paren(string)
      "(".b + literal(string) + ")".b
    end

    def literal(string)
      encoded = string.to_s.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?")
      encoded.b.gsub("\\".b, "\\\\".b).gsub("(".b, "\\(".b).gsub(")".b, "\\)".b)
    end

    def num(value)
      format("%.2f", value)
    end

    def build_pdf(stream, title:)
      objects = [
        "<< /Type /Catalog /Pages 2 0 R >>".b,
        "<< /Type /Pages /Count 1 /Kids [3 0 R] >>".b,
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 #{num(PAGE_W)} #{num(PAGE_H)}] /Contents 4 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> >>".b,
        "<< /Length #{stream.bytesize} >>\nstream\n".b + stream + "\nendstream".b,
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>".b,
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>".b,
        "<< /Title #{paren(title)} /Producer (Rocketbox) >>".b
      ]

      out = +"%PDF-1.4\n".b
      offsets = []
      objects.each_with_index do |object, index|
        offsets << out.bytesize
        out << "#{index + 1} 0 obj\n".b << object << "\nendobj\n".b
      end

      xref = out.bytesize
      out << "xref\n0 #{objects.size + 1}\n".b
      out << "0000000000 65535 f \n".b
      offsets.each { |offset| out << format("%010d 00000 n \n", offset).b }
      out << "trailer\n<< /Size #{objects.size + 1} /Root 1 0 R /Info 7 0 R >>\n".b
      out << "startxref\n#{xref}\n%%EOF\n".b
      out
    end
end
