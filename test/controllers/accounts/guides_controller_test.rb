# frozen_string_literal: true

require "test_helper"

class Accounts::GuidesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    @guide = guides(:barbershop)
    @chapter = guide_chapters(:visual_appeal)
    @rule = guide_rules(:facade)
    @rule.update!(prompt: "Clear the facade glass.")
  end

  test "index lists guides under Studio" do
    get studio_guides_url(account: @admin.id)
    assert_response :success
    assert_select "a[href=?]", studio_guide_path(@guide, account: @admin.id), text: /Barbershop/
    assert_select "a[href=?][aria-selected=true]", studio_guides_path(account: @admin.id), text: /Guides/
  end

  test "guide chapter and rule have dedicated urls and show prompt" do
    @rule.examples.destroy_all
    @rule.examples.create!(
      before_description: "Sticker clutter",
      after_description: "Clear facade",
      before_image: { io: file_fixture("logo.png").open, filename: "cluttered.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "clean.png", content_type: "image/png" }
    )

    get studio_guide_url(@guide, account: @admin.id)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_path(@guide, account: @admin.id)
    assert_select "a[href=?]", studio_guide_chapter_path(@guide, @chapter, account: @admin.id)
    assert_select "a[href=?][target=_blank]", guide_path(@guide, account: nil), text: /Open/
    # Extended body (same as public chapters) — no public Contents/TOC or chapter prev/next
    assert_select "nav[aria-label='Contents']", count: 0
    assert_select "nav[aria-label='Chapters']", count: 0
    assert_select "section##{@rule.fragment}"
    assert_select "h2", text: @rule.title
    assert_select "img[alt='Sticker clutter']"
    assert_select "img[alt='Clear facade']"

    get studio_guide_chapter_url(@guide, @chapter, account: @admin.id)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_chapter_path(@guide, @chapter, account: @admin.id)
    assert_select "a[href=?]", studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
    assert_select "a[href=?][target=_blank]", guide_chapter_path(@guide, @chapter, account: nil), text: /Open/
    assert_select "h2", text: @chapter.title
    assert_select "nav[aria-label='Contents']", count: 0
    assert_select "nav[aria-label='Chapters'] a[href=?][aria-label=?]",
      studio_guide_chapter_path(guide_chapters(:marketing).guide, guide_chapters(:marketing), account: @admin.id),
      "Next chapter: Marketing"
    assert_select "section##{@rule.fragment}"
    assert_select "h2", text: @rule.title
    assert_select "img[alt='Clear facade']"

    get studio_guide_chapter_rule_url(@guide, @chapter, @rule.number, account: @admin.id)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
    assert_select "h2", text: @rule.title
    assert_select "a[href=?][target=_blank]", guide_chapter_path(@guide, @chapter, account: nil, anchor: @rule.fragment), text: /Open/
    assert_select "*", text: /Clear the facade glass/
    assert_select "*", text: /Studio only/
    assert_select "a[href=?]", new_studio_guide_chapter_rule_example_path(@guide, @chapter, @rule.number, account: @admin.id), text: /Add example/
  end


  test "non-admin is blocked" do
    sign_in_as(users(:lazaro_nixon))
    get studio_guides_url
    assert_redirected_to root_path
  end

  test "guide Markdown is public and lists chapters rules prompts examples" do
    @rule.examples.create!(
      before_description: "Sticker clutter",
      after_description: "Clear facade",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )
    delete sign_out_url

    get studio_guide_url(@guide, format: :md)
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "# Guide: #{@guide.title}"
    assert_includes response.body, "Slug: `#{@guide.slug}`"
    assert_includes response.body, "## Chapter 1 — #{@chapter.title}"
    assert_includes response.body, "### Rule ##{@rule.number} — #{@rule.title}"
    assert_includes response.body, "Clear the facade glass."
    assert_includes response.body, "One sign on the facade."
    assert_includes response.body, "Sticker clutter"
    assert_includes response.body, "Clear facade"
    assert_includes response.body, "before.png"
    assert_includes response.body, "after.png"
    assert_includes response.body, "docs/PRESET.md"
    assert_match %r{/rails/active_storage/}, response.body

    get studio_guide_url(@guide)
    # authenticate_admin! (HTML still requires admin); allow_public_access? covers public GuidesController too.
    assert_redirected_to root_path
  end
end
