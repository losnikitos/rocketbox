# frozen_string_literal: true

# Redcarpet HTML renderer for guide bodies: resolves rule: links to chapter anchors.
class GuideMarkdownRenderer < Redcarpet::Render::HTML
  def initialize(guide:, url_helpers:, **options)
    @guide = guide
    @url_helpers = url_helpers
    super(**options)
  end

  def link(link, title, content)
    if link.to_s.start_with?("rule:")
      rule_link(link.delete_prefix("rule:")) || content.to_s
    else
      super
    end
  end

  private

    def rule_link(target)
      rule = GuideRuleLinks.resolve(@guide, target)
      return unless rule

      href = @url_helpers.vertical_guide_chapter_path(
        rule.guide.vertical_slug,
        rule.guide,
        rule.chapter,
        anchor: rule.fragment
      )
      label = GuideRuleLinks.link_label(rule)
      %(<a href="#{ERB::Util.html_escape(href)}" class="guide-rule-link">#{ERB::Util.html_escape(label)}</a>)
    end
end
