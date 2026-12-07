# frozen_string_literal: true

# Cross-links between rules in the same guide via Markdown `rule:` URLs.
# Authors write [label](rule:83) or [label](rule:some-slug); rendering shows "#83 Title"
# linking to the chapter page anchor #rule-{slug} (not a standalone rule page).
module GuideRuleLinks
  LINK_RE = /\[([^\]]*)\]\(rule:([^)\s]+)\)/
  MARKDOWN_LINK_RE = /!\[[^\]]*\]\([^)]+\)|\[[^\]]*\]\([^)]+\)/
  private_constant :LINK_RE, :MARKDOWN_LINK_RE

  module_function

  def targets_in(text)
    text.to_s.scan(LINK_RE).map { |_label, target| target.to_s.strip }.uniq
  end

  def resolve(guide, target)
    return if guide.nil?

    key = target.to_s.strip
    return if key.blank?

    scope = guide.rules
    if key.match?(/\A\d+\z/)
      scope.find_by(number: key.to_i)
    else
      scope.friendly.find(key)
    end
  rescue ActiveRecord::RecordNotFound
    nil
  end

  def unresolved_targets(text, guide:)
    targets_in(text).reject { resolve(guide, it) }
  end

  def link_label(rule) = "##{rule.number} #{rule.title}"

  # Turn legacy bare #N / phrase (#N) citations into [text](rule:N) Markdown.
  # Protects existing Markdown links; skips ranges like #20–22.
  def convert_number_citations(body)
    text = body.to_s.dup
    protected = []

    protect = ->(value) {
      value.gsub(MARKDOWN_LINK_RE) do |match|
        protected << match
        "\u0000LINK#{protected.length - 1}\u0000"
      end
    }

    text = protect.call(text)

    # (#50, #91) or (#22, #104) → [#50](rule:50), [#91](rule:91)
    text = text.gsub(/\((#\d+(?:[ \t]*,[ \t]*#\d+)+)\)/) do
      $1.scan(/#(\d+)/).flatten.map { |n| "[##{n}](rule:#{n})" }.join(", ")
    end
    text = protect.call(text)

    # names (#83) / Staff (#124) / the full price (#80) — same line only
    # Escape \# under /x — otherwise # starts a regex comment.
    text = text.gsub(
      /
        (
          (?:the[ \t]+(?:[\w][\w'’\-]*[ \t]+){0,2}[\w][\w'’\-]*)
          |
          (?:[\w][\w'’\-]*)
        )
        [ \t]*\(\#(\d+)\)
      /x
    ) do
      "[#{$1}](rule:#{$2})"
    end
    text = protect.call(text)

    # Lone (#64)
    text = text.gsub(/\(#(\d+)\)/) { "[##{$1}](rule:#{$1})" }
    text = protect.call(text)

    # Bare #83 — not a Markdown heading (# Title) and not a range (#20–22)
    text = text.gsub(/(?<![\/\w:])#(\d+)\b(?![–\-]\d)/) do
      "[##{$1}](rule:#{$1})"
    end

    text.gsub(/\u0000LINK(\d+)\u0000/) { protected[$1.to_i] }
  end
end
