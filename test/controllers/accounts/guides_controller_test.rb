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
    get studio_guide_url(@guide, account: @admin.id)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_path(@guide, account: @admin.id)
    assert_select "a[href=?]", studio_guide_chapter_path(@guide, @chapter, account: @admin.id)
    assert_select "a[href=?][target=_blank]", guide_path(@guide, account: nil), text: /Open/

    get studio_guide_chapter_url(@guide, @chapter, account: @admin.id)
    assert_response :success
    assert_select "nav[aria-label='Guide outline']"
    assert_select "a[href=?][aria-selected=true]", studio_guide_chapter_path(@guide, @chapter, account: @admin.id)
    assert_select "a[href=?]", studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
    assert_select "a[href=?][target=_blank]", guide_chapter_path(@guide, @chapter, account: nil), text: /Open/
    assert_select "h2", text: @chapter.title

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
end
