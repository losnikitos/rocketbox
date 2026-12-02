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

  test "cover prefers first markdown image in the body" do
    a = articles(:fresha_pricing)
    a.body = <<~MD
      Intro text.

      ![Shop](https://cdn.example.com/shop.jpg "Shop")

      More.
    MD
    assert_equal "https://cdn.example.com/shop.jpg", a.cover
  end

  test "cover skips blob data and relative markdown images" do
    a = articles(:fresha_pricing)
    a.body = <<~MD
      ![x](blob:http://localhost/aef335eb562a1da6957ce25a574b4aa1)
      ![y](/assets/logo/mark-240.png)
      ![z](data:image/svg+xml,%3Csvg%3E)
      ![ok](//cdn.example.com/remote.jpg)
    MD
    assert_equal "//cdn.example.com/remote.jpg", a.cover
  end

  test "cover falls back to first attached image" do
    a = articles(:fresha_pricing)
    a.body = "## No images here"
    a.images.attach(
      io: File.open(Rails.root.join("test/fixtures/files/rendered.jpg")),
      filename: "cover.jpg",
      content_type: "image/jpeg"
    )
    assert_equal a.images.first, a.cover
  end
end
