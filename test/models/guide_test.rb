# frozen_string_literal: true

require "test_helper"

class GuideTest < ActiveSupport::TestCase
  test "access helpers and open? stay ungated" do
    guide = guides(:barbershop)

    assert guide.free?
    assert_not guide.members?
    assert_equal "Free", guide.access_label
    assert guide.open?

    guide.access = "members"
    assert guide.members?
    assert_equal "Members", guide.access_label
    assert guide.open?
  end

  test "rejects unknown access" do
    guide = guides(:barbershop)
    guide.access = "paid"

    assert_not guide.valid?
    assert_includes guide.errors[:access], "is not included in the list"
  end

  test "cover_color allow-list and classes" do
    guide = guides(:barbershop)

    assert_equal "teal", guide.cover_color
    assert_equal "bg-teal-800", guide.cover_classes[:base]
    assert_includes guide.cover_classes[:gradient], "from-teal-800"

    guide.cover_color = "indigo"
    assert guide.valid?
    assert_equal "bg-indigo-900", guide.cover_classes[:base]

    guide.cover_color = "magenta"
    assert_not guide.valid?
    assert_includes guide.errors[:cover_color], "is not included in the list"
  end

  test "language school uses a different cover colour" do
    assert_equal "indigo", guides(:language_school).cover_color
    assert_not_equal guides(:barbershop).cover_color, guides(:language_school).cover_color
  end

  test "rule label and fragment" do
    rule = guide_rules(:facade)

    assert_equal "Rule #10", rule.label
    assert_equal "rule-#{rule.slug}", rule.fragment
    assert_equal "rule-10", rule.number_fragment
  end

  test "chapter previous and next follow position" do
    first = guide_chapters(:interior_and_exterior)
    staff = guide_chapters(:staff)
    last = guide_chapters(:marketing)

    assert_nil first.previous_chapter
    assert_equal staff, first.next_chapter
    assert_equal first, staff.previous_chapter
    assert_equal last, staff.next_chapter
    assert_equal staff, last.previous_chapter
    assert_nil last.next_chapter
  end
end
