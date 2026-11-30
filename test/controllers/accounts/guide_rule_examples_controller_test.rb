# frozen_string_literal: true

require "test_helper"

class Accounts::GuideRuleExamplesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    @guide = guides(:barbershop)
    @chapter = guide_chapters(:interior_and_exterior)
    @rule = guide_rules(:facade)
  end

  test "create adds a before/after example on the rule" do
    assert_difference -> { @rule.examples.count }, 1 do
      post studio_guide_chapter_rule_examples_url(@guide, @chapter, @rule.number, account: @admin.id), params: {
        guide_rule_example: {
          before_description: "Sticker clutter",
          after_description: "Clear facade",
          before_image: fixture_file_upload("logo.png", "image/png"),
          after_image: fixture_file_upload("logo.png", "image/png")
        }
      }
    end

    example = @rule.examples.ordered.last
    assert_redirected_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
    assert_equal "Sticker clutter", example.before_description
    assert_equal "Clear facade", example.after_description
    assert example.before_image.attached?
    assert example.after_image.attached?
  end

  test "update changes captions and images" do
    example = @rule.examples.create!(
      before_description: "Old before",
      after_description: "Old after",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    patch studio_guide_chapter_rule_example_url(@guide, @chapter, @rule.number, example, account: @admin.id), params: {
      guide_rule_example: {
        before_description: "New before",
        after_description: "New after",
        after_image: fixture_file_upload("logo.png", "image/png")
      }
    }

    assert_redirected_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
    example.reload
    assert_equal "New before", example.before_description
    assert_equal "New after", example.after_description
    assert example.after_image.attached?
  end

  test "destroy removes the example" do
    example = @rule.examples.create!(
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    assert_difference -> { @rule.examples.count }, -1 do
      delete studio_guide_chapter_rule_example_url(@guide, @chapter, @rule.number, example, account: @admin.id)
    end

    assert_redirected_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number, account: @admin.id)
  end

  test "new and edit render for admin" do
    example = @rule.examples.create!(
      before_description: "Before",
      after_description: "After",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    get new_studio_guide_chapter_rule_example_url(@guide, @chapter, @rule.number, account: @admin.id)
    assert_response :success
    assert_select "h1", text: "Add example"

    get edit_studio_guide_chapter_rule_example_url(@guide, @chapter, @rule.number, example, account: @admin.id)
    assert_response :success
    assert_select "h1", text: "Edit example"
  end

  test "non-admin is blocked" do
    sign_in_as(users(:lazaro_nixon))
    get new_studio_guide_chapter_rule_example_url(@guide, @chapter, @rule.number)
    assert_redirected_to root_path
  end
end
