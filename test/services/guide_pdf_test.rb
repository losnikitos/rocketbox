# frozen_string_literal: true

require "test_helper"

class GuidePdfTest < ActiveSupport::TestCase
  test "print HTML uses handbook layout traits and existing chapter and rule copy" do
    guide = guides(:barbershop)
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    chapter.callouts.create!(
      kind: "important",
      title: "Glass first",
      body: "Walk-ins judge the glass.",
      position: 0
    )
    rule.update!(priority: 3, money_cost: 1, time_cost: 2, body: "One sign on the **facade**.")

    html = GuidePdf.html(guide)

    assert_includes html, "Newsreader"
    assert_includes html, "tailwindcss"
    assert_includes html, "@rocketbox"
    assert_includes html, "Barbershop"
    assert_includes html, "bg-signal-yellow"
    assert_includes html, "Contents"
    assert_includes html, chapter.title
    assert_includes html, "Keep the facade clear"
    assert_includes html, "<strong>facade</strong>"
    assert_includes html, "Glass first"
    assert_includes html, "Walk-ins judge the glass."
    assert_includes html, "Exercise"
    assert_includes html, "Table 1.1"
    assert_includes html, "Priority."
    assert_includes html, "Figure 0.1"
    assert_match(/counter\(page\).*counter\(pages\)/m, html)
  end

  test "renders a PDF when Chrome is available" do
    Ferrum::Browser.new.quit rescue skip("Chrome not available")

    pdf = GuidePdf.render(guides(:barbershop))

    assert pdf.start_with?("%PDF")
    assert_operator pdf.bytesize, :>, 1_000
  end
end
