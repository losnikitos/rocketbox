# frozen_string_literal: true

require "test_helper"

class Accounts::GuidesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    @guide = guides(:barbershop)
    @chapter = guide_chapters(:interior_and_exterior)
    @rule = guide_rules(:facade)
    @rule.update!(prompt: "Clear the facade glass.")
  end

  test "index lists guides under Studio" do
    get studio_guides_url
    assert_response :success
    assert_select "a[href=?]", studio_guide_path(@guide), text: /Barbershop/
    assert_select "a[href=?][aria-selected=true]", studio_guides_path, text: /Guides/
  end

  test "guide chapter and rule browse like public reading with outline tree" do
    @rule.examples.destroy_all
    @rule.examples.create!(
      before_description: "Sticker clutter",
      after_description: "Clear facade",
      before_image: { io: file_fixture("logo.png").open, filename: "cluttered.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "clean.png", content_type: "image/png" }
    )

    get studio_guide_url(@guide)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_path(@guide)
    assert_select "a[href=?]", chapter_studio_guide_path(@guide, @chapter)
    assert_select "a[href=?][target=_blank]", vertical_guide_path(@guide.vertical_slug, @guide), text: /Open/
    assert_select "nav[aria-label='Contents']", count: 0
    assert_select "section##{@rule.fragment}"
    assert_select "h2", text: @rule.title
    assert_select "img[alt='Sticker clutter']"
    assert_select "img[alt='Clear facade']"
    assert_select "a", text: /Add example/, count: 0

    get chapter_studio_guide_url(@guide, @chapter)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", chapter_studio_guide_path(@guide, @chapter)
    assert_select "a[href=?]", chapter_rule_studio_guide_path(@guide, @chapter, @rule.number)
    assert_select "a[href=?][target=_blank]", vertical_guide_chapter_path(@guide.vertical_slug, @guide, @chapter), text: /Open/
    assert_select "h2", text: @chapter.title
    assert_select "nav[aria-label='Contents']", count: 0
    assert_select "nav[aria-label='Chapters'] a[href=?][aria-label=?]",
      chapter_studio_guide_path(guide_chapters(:staff).guide, guide_chapters(:staff)),
      "Next chapter: Staff"
    assert_select "section##{@rule.fragment}"
    assert_select "img[alt='Clear facade']"

    get chapter_rule_studio_guide_url(@guide, @chapter, @rule.number)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", chapter_rule_studio_guide_path(@guide, @chapter, @rule.number)
    assert_select "h2", text: @rule.title
    assert_select "a[href=?][target=_blank]", vertical_guide_chapter_path(@guide.vertical_slug, @guide, @chapter, anchor: @rule.fragment), text: /Open/
    assert_select "[id^=guide-rule-admin-links-#{@rule.id}-]", text: /Clear the facade glass/
    assert_select "a", text: /Add example/, count: 0
    assert_select "a", text: /Edit/, count: 0
  end

  test "non-admin is blocked" do
    sign_in_as(users(:lazaro_nixon))
    get studio_guides_url
    assert_redirected_to root_path
  end
end
