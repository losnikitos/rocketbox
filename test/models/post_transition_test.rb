# frozen_string_literal: true

require "test_helper"

class PostTransitionTest < ActiveSupport::TestCase
  test "position is unique per post" do
    post = Post.create!(preset_slug: "guide-promo", source: "", rules: [ 10 ])
    post.transitions.create!(position: 0)
    dup = post.transitions.build(position: 0)
    assert_not dup.valid?
    assert_includes dup.errors[:position], "has already been taken"
  end

  test "transition_for! finds or creates by position" do
    post = Post.create!(preset_slug: "guide-promo", source: "", rules: [ 10 ])
    a = post.transition_for!(0)
    b = post.transition_for!(0)
    assert_equal a, b
    assert_equal 0, a.position
  end

  test "scenes expose uploaded transition video" do
    post = Post.create!(preset_slug: "guide-promo", source: "", rules: [ 10 ])
    transition = post.transition_for!(0)
    transition.video.attach(
      io: File.open(Rails.root.join("test/fixtures/files/rendered.mp4")),
      filename: "cut.mp4",
      content_type: "video/mp4"
    )

    scene = post.scenes.find { it.slug == "transition-0" }
    assert scene.uploaded_video?
    assert_equal transition, scene.video
  end

  test "uploading or removing a transition video wipes renders only" do
    post = Post.create!(preset_slug: "guide-promo", source: "", rules: [ 10 ])
    attach_frame!(post, position: 1, rule_number: 10)
    post.renders.create!(status: :done)
    assert_equal 1, post.frames.count

    transition = post.transition_for!(0)
    transition.video.attach(
      io: File.open(Rails.root.join("test/fixtures/files/rendered.mp4")),
      filename: "cut.mp4",
      content_type: "video/mp4"
    )
    post.invalidate_renders!
    assert_equal 1, post.frames.reload.count
    assert_equal 0, post.renders.reload.count
  end

  private

    def attach_frame!(post, position:, rule_number:)
      frame = post.frames.create!(position:, rule_number:)
      frame.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "frame.png", content_type: "image/png")
      frame
    end
end
