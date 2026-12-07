# frozen_string_literal: true

require "test_helper"

class GuideRuleLinksTest < ActiveSupport::TestCase
  setup do
    @guide = guides(:barbershop)
    @facade = guide_rules(:facade)
    @uniform = guide_rules(:uniform)
  end

  test "resolves rule targets by number and slug within the guide" do
    assert_equal @facade, GuideRuleLinks.resolve(@guide, "10")
    assert_equal @facade, GuideRuleLinks.resolve(@guide, @facade.slug)
    assert_nil GuideRuleLinks.resolve(@guide, "999")
    assert_nil GuideRuleLinks.resolve(@guide, "missing-slug")
  end

  test "targets_in extracts rule: urls" do
    body = "See [names](rule:10) and [staff](rule:#{@uniform.slug})."
    assert_equal [ "10", @uniform.slug ], GuideRuleLinks.targets_in(body)
  end

  test "convert_number_citations turns phrase and bare hashes into rule: links" do
    source = <<~MD
      Menu shows names (#83), minutes (#145), and the full price (#80).
      Till and receipts work (#50, #91).
      Staff (#124) handles hire paperwork.
      #20 is the minimum.
      Marketing rules #20–22 stay a range.
      Already [linked](rule:10) stays put.
    MD

    converted = GuideRuleLinks.convert_number_citations(source)

    assert_includes converted, "[names](rule:83)"
    assert_includes converted, "[minutes](rule:145)"
    assert_includes converted, "[the full price](rule:80)"
    assert_includes converted, "[#50](rule:50), [#91](rule:91)"
    assert_includes converted, "[Staff](rule:124)"
    assert_includes converted, "[#20](rule:20) is the minimum"
    assert_includes converted, "Marketing rules #20–22 stay a range"
    assert_includes converted, "[linked](rule:10)"
    assert_equal 1, converted.scan("rule:10").size
  end

  test "convert skips markdown headings" do
    source = "# Title\n\nSee neckline (#111)."
    converted = GuideRuleLinks.convert_number_citations(source)
    assert_includes converted, "# Title"
    assert_includes converted, "[neckline](rule:111)"
  end
end
