# frozen_string_literal: true

require "test_helper"

class GuideRuleExampleTest < ActiveSupport::TestCase
  setup do
    @rule = guide_rules(:facade)
  end

  test "belongs to guide rule and cascades destroy" do
    example = @rule.examples.create!(
      before_description: "Messy",
      after_description: "Tidy",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    assert_equal @rule, example.guide_rule
    assert_includes @rule.examples, example
    assert example.before_image.attached?
    assert example.after_image.attached?

    @rule.destroy!
    assert_raises(ActiveRecord::RecordNotFound) { example.reload }
  end

  test "requires before and after images" do
    example = @rule.examples.new(before_description: "A", after_description: "B")

    assert_not example.valid?
    assert_includes example.errors[:before_image], "can't be blank"
    assert_includes example.errors[:after_image], "can't be blank"
  end

  test "assigns position and label fallbacks" do
    first = @rule.examples.create!(
      before_image: { io: file_fixture("logo.png").open, filename: "b1.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "a1.png", content_type: "image/png" }
    )
    second = @rule.examples.create!(
      before_description: "Clutter",
      after_description: "Clear",
      before_image: { io: file_fixture("logo.png").open, filename: "b2.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "a2.png", content_type: "image/png" }
    )

    assert_equal 1, first.position
    assert_equal 2, second.position
    assert_equal "Before", first.before_label
    assert_equal "After", first.after_label
    assert_equal "Clutter", second.before_label
    assert_equal "Clear", second.after_label
    assert_equal "example-#{second.id}", second.fragment
    assert_equal "example-#{second.id}-before", second.before_fragment
    assert_equal "example-#{second.id}-after", second.after_fragment
    assert_equal "photo", first.frame
    assert_not first.phone_frame?
  end

  test "phone frame is allowed and marked" do
    example = @rule.examples.create!(
      frame: "phone",
      before_image: { io: file_fixture("logo.png").open, filename: "b.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "a.png", content_type: "image/png" }
    )

    assert_equal "phone", example.frame
    assert example.phone_frame?

    bad = @rule.examples.new(
      frame: "tablet",
      before_image: { io: file_fixture("logo.png").open, filename: "b.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "a.png", content_type: "image/png" }
    )
    assert_not bad.valid?
    assert_includes bad.errors[:frame], "is not included in the list"
  end
end
