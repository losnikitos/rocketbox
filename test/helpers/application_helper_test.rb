# frozen_string_literal: true

require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "upload_day_label buckets" do
    travel_to Time.zone.local(2026, 9, 26, 12) do # Saturday
      assert_equal "Today", upload_day_label(Date.new(2026, 9, 26))
      assert_equal "Yesterday", upload_day_label(Date.new(2026, 9, 25))
      assert_equal "Thursday", upload_day_label(Date.new(2026, 9, 24))
      assert_equal "Monday", upload_day_label(Date.new(2026, 9, 21))
      assert_equal "Sun 20 Sep", upload_day_label(Date.new(2026, 9, 20))
      assert_equal "Fri 26 Dec 2025", upload_day_label(Date.new(2025, 12, 26))
    end
  end

  test "render_markdown keeps tables and strips scripts" do
    html = render_markdown("| a |\n| --- |\n| 1 |\n\n<script>alert(1)</script>")
    assert_includes html, "<td>1</td>"
    assert_not_includes html, "<script"
  end

  test "render_markdown keeps paragraph and numbered list structure" do
    html = render_markdown("First paragraph.\n\nSecond paragraph.\n\n1. One\n2. Two\n")
    assert_includes html, "<p>First paragraph.</p>"
    assert_includes html, "<p>Second paragraph.</p>"
    assert_includes html, "<ol>"
    assert_includes html, "<li>One</li>"
    assert_not_includes html, "<br>"
  end

  test "render_guide_markdown shows number and title for rule: links" do
    guide = guides(:barbershop)
    target = guide_rules(:uniform)
    html = render_guide_markdown("Menu shows [names](rule:#{target.number}).", guide: guide)
    chapter_path = vertical_guide_chapter_path(guide.vertical_slug, guide, target.chapter, anchor: target.fragment)

    assert_includes html, "guide-rule-link"
    assert_includes html, "##{target.number} #{target.title}"
    assert_includes html, %(href="#{chapter_path}")
    assert_not_includes html, "/rules/"
    assert_not_includes html, "target=\"_blank\""
  end
end
