# frozen_string_literal: true

require "test_helper"

class GuideCalloutTest < ActiveSupport::TestCase
  test "important callout belongs to a chapter and sorts into entries" do
    chapter = guide_chapters(:interior_and_exterior)
    callout = chapter.callouts.create!(
      kind: "important",
      title: "Glass first",
      body: "Clear the stickers.",
      position: 0
    )

    assert callout.important?
    assert_equal "callout-#{callout.id}", callout.fragment
    assert_equal callout, chapter.entries.first
    assert_includes chapter.entries, guide_rules(:facade)
  end

  test "rejects unknown kind" do
    callout = GuideCallout.new(
      chapter: guide_chapters(:interior_and_exterior),
      kind: "note",
      body: "x",
      position: 1
    )
    assert_not callout.valid?
    assert_includes callout.errors[:kind], "is not included in the list"
  end
end
