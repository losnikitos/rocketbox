# frozen_string_literal: true

require "test_helper"

class ArticleTest < ActiveSupport::TestCase
  test "slug comes from name and is unique" do
    a = Article.create!(name: "Booksy UK", summary: "Flat £40", body: "Details")
    assert_equal "booksy-uk", a.slug

    b = Article.create!(name: "Booksy UK", summary: "Again", body: "More")
    assert_match(/\Abooksy-uk-/, b.slug)
    assert_not_equal a.slug, b.slug
  end

  test "source_url must be http(s) when present" do
    a = Article.new(name: "X", body: "y", source_url: "javascript:alert(1)")
    assert_not a.valid?
    assert_includes a.errors[:source_url], "must start with http:// or https://"

    a.source_url = "https://example.com/page"
    assert a.valid?
  end
end
