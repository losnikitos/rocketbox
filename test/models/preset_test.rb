# frozen_string_literal: true

require "test_helper"

class PresetTest < ActiveSupport::TestCase
  test "guide promo is a Preset subclass with guide-backed overlays" do
    preset = Preset.find("guide-promo")
    assert_kind_of Preset::GuidePromo, preset
    assert_equal Preset::SIZE, preset.size
    assert_includes preset.overlays.map(&:number), 10
    assert_equal "Keep the facade clear", preset.overlay_text(10)
  end

  test "guide promo scenes follow still → overlay → transition → … → cta" do
    media = bank_media!
    post = Post.create!(preset_slug: "guide-promo", source: media.id.to_s, rules: [ 10, 12 ])
    frame1 = attach_frame!(post, position: 1, rule_number: 10)
    frame2 = attach_frame!(post, position: 2, rule_number: 12)
    preset = post.preset
    scenes = preset.scenes_for(post)

    assert_equal %i[still overlay transition still overlay transition still cta], scenes.map(&:kind)
    assert_equal "v0", scenes.first.slug
    assert_equal "cta", scenes.last.slug
    assert_includes scenes.find { it.slug == "overlay-10" }.text, "#10"
    assert_equal "/barbershops/guides/barbershop", scenes.last.href
    assert_equal frame1, scenes.find { it.slug == "v1" }.image
    assert_equal frame2, scenes.find { it.slug == "v2" }.image
  end

  test "source without frames still emits overlay → transition → empty still per rule" do
    media = bank_media!
    preset = Preset.find("guide-promo")
    post = Post.new(preset_slug: preset.slug, source: media.id.to_s, rules: [ 10, 12 ])
    scenes = preset.scenes_for(post)

    assert_equal %i[still overlay transition still overlay transition still cta], scenes.map(&:kind)
    assert_equal media, scenes.find { it.slug == "overlay-10" }.image
    assert_nil scenes.find { it.slug == "v1" }.image
    assert_nil scenes.find { it.slug == "overlay-12" }.image
    assert_nil scenes.find { it.slug == "v2" }.image
    assert_nil scenes.last.image
  end

  test "empty post is just source still then CTA" do
    preset = Preset.find("guide-promo")
    post = Post.new(preset.default_post_attrs)
    scenes = preset.scenes_for(post)

    assert_equal %i[still cta], scenes.map(&:kind)
    assert_nil scenes.first.image
  end

  test "bank media and post frame resolve to blob previews" do
    media = bank_media!
    assert_match %r{\Adata:image/png;base64,}, Preset.image_data_url(media)
    assert_match %r{/rails/active_storage/}, Preset.preview_url(media)

    post = Post.create!(preset_slug: "guide-promo", source: "", rules: [ 10 ])
    frame = attach_frame!(post, position: 1, rule_number: 10)
    assert_match %r{\Adata:image/png;base64,}, Preset.image_data_url(frame)
    assert_match %r{/rails/active_storage/}, Preset.preview_url(frame)
  end

  test "guide promo overlay timing hard-cuts and lasts the card; confused plays on the still before it" do
    preset = Preset.find("guide-promo")
    post = Post.new(preset_slug: preset.slug, source: "", rules: [ 10 ])
    overlay = preset.scenes_for(post).find(&:overlay?)

    assert_equal 2.0, preset.overlay_duration
    assert_equal 2.0, preset.hold_seconds(overlay)
    assert preset.animated?(overlay)
    assert preset.hard_cut_before?(overlay)
    assert_not preset.animated?(preset.scenes_for(post).find(&:cta?))
    assert preset.animated?(preset.scenes_for(post).find(&:still?)), "still before an overlay plays confused"
    assert_not preset.scenes_for(Post.new(preset_slug: preset.slug, source: "", rules: [])).first.confused
  end

  test "preview segments map one-to-one with scenes and use hold or fade durations" do
    media = bank_media!
    post = Post.create!(preset_slug: "guide-promo", source: media.id.to_s, rules: [ 10 ])
    attach_frame!(post, position: 1, rule_number: 10)
    segments = post.preview_segments

    assert_equal %w[v0 overlay-10 transition-0 v1 cta], segments.map(&:slug)
    assert_equal [ 1.0, 2.0, 0.5, 1.0, 2.0 ], segments.map(&:duration)
    assert_in_delta 6.5, post.preview_duration, 0.001
    assert_equal 0.0, segments.first.start
    assert_in_delta 1.0, segments[1].start, 0.001
    assert_equal 0.5, post.preset.transition_fade_seconds
    assert_equal 1.0, post.preset.still_hold_seconds
    assert_equal 2.0, post.preset.cta_hold_seconds
    anim = post.preset.animation
    assert_equal anim["still_hold_s"], post.preset.still_hold_seconds
    assert_equal anim["cta_hold_s"], post.preset.cta_hold_seconds
    assert_equal anim["transition_fade_s"], post.preset.transition_fade_seconds
    assert_equal anim["card_s"], post.preset.overlay_duration
  end

  test "guide promo animation defaults expose handoff JSON shape" do
    preset = Preset.find("guide-promo")
    anim = preset.animation

    assert_equal "guide-promo", anim["preset"]
    assert_equal 8, anim["version"]
    assert_equal "linear", anim["easing"]
    assert_equal 0.0, anim["confused_at_s"]
    assert_equal 2.0, anim["card_s"]
    assert_equal 1.0, anim["still_hold_s"]
    assert_equal 2.0, anim["cta_hold_s"]
    assert_equal 0.5, anim["transition_fade_s"]
    assert_equal 1.0, preset.still_hold_seconds
    assert_equal 2.0, preset.cta_hold_seconds
    assert_equal 0.5, preset.transition_fade_seconds
    assert_equal 5, anim["card"]["rotate_deg"]
    assert_not anim["card"].key?("from_y_pct")
    assert anim["confused"].key?("bottom_cqi")
    assert_not anim["idea"].key?("bottom_cqi")
    assert_equal 1.0, anim["idea"]["burst_s"]
    assert_includes preset.animation_json, '"preset": "guide-promo"'
  end

  test "animated canvas loads normal assets and the shared Stimulus scene" do
    post = Post.create!(preset_slug: "guide-promo", source: bank_media!.id.to_s, rules: [ 10 ])
    preset = post.preset
    sticker = PostSticker.new(preset_slug: preset.slug, slug: "idea", name: "Idea", position: 0)
    sticker.image.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "idea.png", content_type: "image/png")
    sticker.save!
    html = ApplicationController.render(
      template: "accounts/posts/canvas", layout: false,
      assigns: { post:, preset:, scene: preset.scenes_for(post).find(&:overlay?) },
      locals: { animate: true }
    )
    doc = Nokogiri::HTML(html)
    assert_equal 1, doc.css('link[rel="stylesheet"][href*="tailwind"]').size
    imports = JSON.parse(doc.at_css('script[type="importmap"]').text).fetch("imports")
    assert imports.key?("controllers/guide_promo_controller")
    assert imports.key?("@hotwired/stimulus")
    assert imports.key?("gsap")
    assert imports.key?("lottie-web")
    root = doc.at_css('[data-controller="guide-promo"]')
    assert_equal preset.animation, JSON.parse(root["data-guide-promo-animation-value"])
    assert root.at_css('[data-guide-promo-target="card"]')
    assert root.at_css('[data-guide-promo-target="idea"]')
    assert root.at_css('[data-guide-promo-target="burst"]')
    assert_equal JSON.parse(Preset::GuidePromo.star_burst_json), JSON.parse(root.at_css('[data-guide-promo-target="starBurst"]').text)
    assert_includes html, "window.sceneAnimationReady"
    assert_not_includes html, "GuidePromoOverlay"
    assert_not_includes html, "data:image"
  end

  private

    def bank_media!
      media = LibraryMedia.create!(kind: "photo", folder: Vertical.default.bank_folder, user: nil)
      media.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "logo.png", content_type: "image/png")
      media
    end

    def attach_frame!(post, position:, rule_number:)
      frame = post.frames.create!(position:, rule_number:)
      frame.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "frame.png", content_type: "image/png")
      frame
    end
end
