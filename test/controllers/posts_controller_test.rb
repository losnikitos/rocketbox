# frozen_string_literal: true

require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    Post.ensure_defaults!
    @post = Post.find_by!(preset_slug: "guide-promo")
  end

  test "index and scenes filmstrip render" do
    get posts_url
    assert_response :success
    assert_select "ul.flex.flex-col"
    assert_select "a[href=?]", post_path(@post)
    assert_select "li .flex > span.bg-ink-100"

    get post_url(@post, view: "scenes")
    assert_response :success
    assert_select "ol[aria-label=Scenes] > li", 2
    assert_select "nav[aria-label=View] a[aria-selected=true]", text: "Scenes"
    assert_select "nav[aria-label=View] a[href=?]", post_path(@post), text: "Preview"
    assert_select "nav[aria-label=View] a[href=?]", post_path(@post, view: "frames"), text: "Frames"
    assert_select "form[action=?]", post_path(@post, view: "scenes")
    assert_select "input[type=hidden][name=view][value=scenes]"
    assert_select "[data-controller=pick] button[aria-label='Source image']"
    assert_select "[data-controller=pick] input[type=hidden][name='post[source]']"

    get canvas_post_url(@post, scene: "v0")
    assert_response :success
  end

  test "continuous preview is the default show view" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    get post_url(@post)
    assert_response :success
    assert_select "nav[aria-label=View] a[aria-selected=true]", text: "Preview"
    assert_select "nav[aria-label=View] a:first-child", text: "Preview"
    assert_select "[data-controller=post-preview]"
    assert_select "[data-post-preview-target=scene]", 5
    assert_select "[data-post-preview-target=segment]", 5
    assert_select '[data-controller="guide-promo"]', count: 2
    assert_select '[data-guide-promo-target="card"]', count: 1
    assert_select "[data-post-preview-guide-promo-outlet]", count: 1
    assert_select "[data-post-preview-target=track]"
    assert_select "[aria-label='Continuous preview']"
    assert_select "form[action=?]", post_path(@post)
    assert_select "input[type=hidden][name=view]", count: 0

    get post_url(@post, view: "preview", scene: "overlay-10")
    assert_response :success
    assert_select "nav[aria-label=View] a[aria-selected=true]", text: "Preview"
    assert_select "[data-controller=post-preview]"
    assert_select "form[action=?]", post_path(@post)
  end

  test "canvas is public and animated by default while editing and rendering remain protected" do
    @post.update!(rules: [ 10 ])
    delete sign_out_url

    get canvas_post_url(@post, scene: "overlay-10")
    assert_response :success
    assert_select '[data-controller="guide-promo"]'
    assert_select 'script[type="importmap"]'
    assert_includes response.body, "window.sceneAnimationReady"

    get canvas_post_url(@post, scene: "overlay-10", animate: false)
    assert_response :success
    assert_select '[data-controller="guide-promo"]', count: 0
    assert_select ".post-overlay-static"

    get canvas_post_url(@post, scene: "missing")
    assert_response :not_found

    get post_url(@post)
    assert_redirected_to sign_in_url
    patch post_url(@post), params: { post: { rules: [] } }
    assert_redirected_to sign_in_url
    post render_post_url(@post)
    assert_redirected_to sign_in_url
  end

  test "frames shows one still preview with version toggle" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10, 11 ])
    attach_frame!(@post, position: 1, rule_number: 10)
    attach_frame!(@post, position: 2, rule_number: 11)
    guide_rules(:facade).update!(prompt: "Clear the facade glass.")
    guide_rules(:uniform).update!(prompt: "Dress the barber in uniform.")

    get post_url(@post, view: "frames")
    assert_response :success
    assert_select "ol[aria-label=Scenes]", count: 0
    assert_select "[data-controller=post-preview]", count: 0
    assert_select "nav[aria-label=View] a[aria-selected=true]", text: "Frames"
    assert_select "nav[aria-label=View] a[href=?]", post_path(@post), text: "Preview"
    assert_select "nav[aria-label=View] a[href=?]", post_path(@post, view: "scenes"), text: "Scenes"
    assert_select "nav[aria-label=Versions] a", 3
    assert_select "nav[aria-label=Versions] a[aria-selected=true]", text: "v0"
    assert_select "nav[aria-label=Versions] a[href=?]", post_path(@post, view: "frames", scene: "v1"), text: "v1"
    assert_select "nav[aria-label=Versions] a[href=?]", post_path(@post, view: "frames", scene: "v2"), text: "v2"
    assert_select "[aria-label='v0 — source']"
    assert_select "button[popovertarget=?]", "post-frame-#{@post.id}-v0"
    assert_select "#post-frame-#{@post.id}-v0[popover]"
    assert_match "Source — no rules applied", response.body
    assert_select "ol[aria-label=Versions]", count: 0
    assert_select "form[action=?]", post_path(@post, view: "frames")
    assert_select "input[type=hidden][name=view][value=frames]"

    get post_url(@post, view: "frames", scene: "v1")
    assert_response :success
    assert_select "nav[aria-label=Versions] a[aria-selected=true]", text: "v1"
    assert_select "[aria-label=v1]"
    assert_select "button[popovertarget=?]", "post-frame-#{@post.id}-v1"
    facade = guide_rules(:facade)
    assert_select "a[href=?][target=_blank]",
      vertical_guide_chapter_path(facade.guide.vertical_slug, facade.guide, facade.chapter, anchor: facade.fragment),
      text: /#10 · Keep the facade clear/
    assert_match "Clear the facade glass.", response.body
    assert_no_match "Dress the barber in uniform.", response.body
  end

  test "studio nav lists media bank and posts" do
    get posts_url
    assert_select "a[href=?]", media_banks_path, text: /Media bank/
    assert_select "a[href=?]", posts_path
  end

  test "transition canvas shows vertical 50/50 split" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    get canvas_post_url(@post, scene: "transition-0")
    assert_response :success
    assert_select "[style*='clip-path: inset(0 50% 0 0)'][style*=background-image]"
    assert_select "[style*='clip-path: inset(0 0 0 50%)'][style*=background-image]"
  end

  test "transition scene shows upload panel and accepts video" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    get post_url(@post, view: "scenes", scene: "transition-0")
    assert_response :success
    assert_select "h2", text: "Transition video"
    assert_select "form[action=?]", post_transition_path(@post, 0)

    video = fixture_file_upload("rendered.mp4", "video/mp4")
    patch post_transition_url(@post, 0), params: { video:, scene: "transition-0" }
    assert_redirected_to post_path(@post, view: "scenes", scene: "transition-0")
    transition = @post.transition_at(0)
    assert transition.video?

    get post_url(@post, view: "scenes", scene: "transition-0")
    assert_select "video[src]"

    delete post_transition_url(@post, 0), params: { scene: "transition-0" }
    assert_redirected_to post_path(@post, view: "scenes", scene: "transition-0")
    assert_nil @post.reload.transition_at(0)
  end

  test "update saves source and ordered rules" do
    media = LibraryMedia.create!(kind: "photo", folder: Vertical.default.bank_folder, user: nil)
    patch post_url(@post), params: {
      post: { preset_slug: "guide-promo", source: media.id.to_s, rules: [ 12, 10 ] }
    }
    assert_redirected_to post_path(@post)
    @post.reload
    assert_equal [ 12, 10 ], @post.rules_list
    assert_equal media.id.to_s, @post.source
  end

  test "create and destroy" do
    media = LibraryMedia.create!(kind: "photo", folder: Vertical.default.bank_folder, user: nil)
    assert_difference -> { Post.count }, 1 do
      post posts_url, params: {
        post: { preset_slug: "guide-promo", source: media.id.to_s, rules: [ 12 ] }
      }
    end
    created = Post.order(:id).last
    assert_equal media.id.to_s, created.source
    assert_redirected_to post_path(created)

    assert_difference -> { Post.count }, -1 do
      delete post_url(created)
    end
    assert_redirected_to posts_path
  end

  test "render enqueues job" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    assert_enqueued_with(job: PostRenderJob) do
      post render_post_url(@post)
    end
    assert_redirected_to post_path(@post)
    assert_equal "pending", PostRender.last.status
  end

  test "post Markdown is public and lists missing frames" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10, 11 ])
    guide_rules(:facade).update!(prompt: "Clear the facade glass.")
    guide_rules(:uniform).update!(prompt: "Dress the barber in uniform.")
    delete sign_out_url

    get post_url(@post, format: :md)
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "# Post ##{@post.id}"
    assert_includes response.body, "docs/POST_FRAMES.md"
    assert_includes response.body, "Clear the facade glass."
    assert_includes response.body, "Dress the barber in uniform."
    assert_includes response.body, "**missing**"
    assert_includes response.body, "Still missing: v1, v2"

    get post_url(@post)
    assert_redirected_to sign_in_url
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
