# frozen_string_literal: true

require "test_helper"

class Accounts::ArticlesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    @article = articles(:fresha_pricing)
  end

  test "index lists articles as cards under Studio grouped by topic" do
    @article.update!(body: "![cover](https://example.com/fresha-cover.jpg)\n\n## Plans\n\n1. Independent\n2. Team\n")
    get articles_url
    assert_response :success
    assert_select "##{dom_id(@article)}.group"
    assert_select "##{dom_id(@article)} a[href=?]", article_path(@article), text: /Fresha pricing UK/
    assert_select "##{dom_id(@article)} img[src=?]", "https://example.com/fresha-cover.jpg"
    assert_select "##{dom_id(@article)}", text: /#{Regexp.escape(@article.slug)}/, count: 0
    assert_select "##{dom_id(article_topics(:booking_software))}", text: /Booking software/
    assert_select "a[href=?][aria-selected=true]", articles_path, text: /Articles/
    assert_select "a[href=?]", articles_path(format: :md), text: /as markdown/
  end

  test "index skips blob markdown covers that would 500 via image_tag/Propshaft" do
    @article.update!(body: "![x](blob:http://localhost/aef335eb562a1da6957ce25a574b4aa1)\n\nBody")
    get articles_url
    assert_response :success
    assert_select "##{dom_id(@article)} img", count: 0
  end

  test "show renders summary source body without slug and polished markdown" do
    @article.update!(body: "## Plans\n\n1. Independent\n2. Team\n\nParagraph one.\n\nParagraph two.")
    get article_url(@article)
    assert_response :success
    assert_select "h1", text: @article.name
    assert_select "header", text: /#{Regexp.escape(@article.slug)}/, count: 0
    assert_select "p", text: /Independent/
    assert_select "a[href=?]", @article.source_url
    assert_select "a[href=?]", article_path(@article, format: :md), text: /as markdown/
    assert_select "button", text: /Delete/
    assert_select ".rb-markdown ol li", minimum: 2
    assert_select ".rb-markdown h2", text: /Plans/
    assert_select ".rb-markdown p", minimum: 2
  end

  test "destroy removes the article" do
    assert_difference -> { Article.count }, -1 do
      delete article_url(@article)
    end
    assert_redirected_to articles_path
  end

  test "non-admin is blocked from HTML" do
    sign_in_as(users(:lazaro_nixon))
    get articles_url
    assert_redirected_to root_path
  end

  test "index and show Markdown are public" do
    delete sign_out_url

    get articles_url(format: :md)
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "# Articles"
    assert_includes response.body, "## Booking software"
    assert_includes response.body, @article.name
    assert_includes response.body, "Slug: `#{@article.slug}`"
    assert_includes response.body, "Topics: Booking software"
    assert_includes response.body, "docs/ARTICLES.md"


    get article_url(@article, format: :md)
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "# #{@article.name}"
    assert_includes response.body, @article.source_url
    assert_includes response.body, "£14.95"
  end

  test "studio articles live under /internal with ?vertical= without account" do
    get articles_url(vertical: Vertical.default, account: @admin.id)
    assert_response :success
    assert_match %r{\A/internal/articles}, path
    assert_equal "barbershops", request.params[:vertical]
    assert_select "select#account_user_id", count: 0
  end
end

