# frozen_string_literal: true

require "test_helper"

class GuideChapterTest < ActiveSupport::TestCase
  test "under_construction defaults false and predicate mirrors the flag" do
    chapter = guide_chapters(:interior_and_exterior)
    assert_equal false, chapter.under_construction
    assert_not chapter.under_construction?

    chapter.update!(under_construction: true)
    assert chapter.under_construction?
  end
end
