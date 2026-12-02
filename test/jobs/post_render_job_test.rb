# frozen_string_literal: true

require "test_helper"

class PostRenderJobTest < ActiveJob::TestCase
  test "assembles an mp4 and attaches it" do
    Post.ensure_defaults!
    post = Post.find_by!(preset_slug: "guide-promo")
    render = post.renders.create!

    stub_screenshots!
    PostRenderJob.perform_now(render)
  ensure
    unstub_screenshots!
    render.reload
    assert render.done?
    assert render.file.attached?
    assert_equal "video/mp4", render.file.content_type
  end

  test "uploaded video transition uses the file when present and still succeeds" do
    media = LibraryMedia.create!(kind: "photo", folder: Vertical.default.bank_folder, user: nil)
    media.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "logo.png", content_type: "image/png")

    post = Post.create!(preset_slug: "guide-promo", source: media.id.to_s, rules: [ 10 ])
    frame = post.frames.create!(position: 1, rule_number: 10)
    frame.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "frame.png", content_type: "image/png")

    transition = post.transition_for!(0)
    transition.video.attach(
      io: File.open(Rails.root.join("test/fixtures/files/rendered.mp4")),
      filename: "cut.mp4",
      content_type: "video/mp4"
    )

    render = post.renders.create!
    stub_screenshots!
    PostRenderJob.perform_now(render)
  ensure
    unstub_screenshots!
    render.reload
    assert render.done?
    assert render.file.attached?
  end

  private

    def stub_screenshots!
      png = File.binread(Rails.root.join("test/fixtures/files/rendered.png"))
      Preset.singleton_class.alias_method :screenshot_original, :screenshot
      Preset.singleton_class.alias_method :screenshot_timeline_original, :screenshot_timeline
      Preset.define_singleton_method(:screenshot) { |*| png }
      Preset.define_singleton_method(:screenshot_timeline) { |*| [ png ] * 3 }
    end

    def unstub_screenshots!
      return unless Preset.respond_to?(:screenshot_original)

      Preset.singleton_class.alias_method :screenshot, :screenshot_original
      Preset.singleton_class.remove_method :screenshot_original
      Preset.singleton_class.alias_method :screenshot_timeline, :screenshot_timeline_original
      Preset.singleton_class.remove_method :screenshot_timeline_original
    end
end
