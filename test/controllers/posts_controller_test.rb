# frozen_string_literal: true

require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    Post.ensure_defaults!
    @post = Post.find_by!(preset_slug: "guide-promo")
  end

  test "index and filmstrip preview render" do
    get posts_url(account: @admin.id)
    assert_response :success
    assert_select "ul.flex.flex-col"
    assert_select "a[href=?]", post_path(@post, account: @admin.id)
    assert_select "li .flex > span.bg-ink-100"

    get post_url(@post, account: @admin.id, view: "preview")
    assert_response :success
    assert_select "ol[aria-label=Scenes] > li", 2
    assert_select "nav[aria-label=Secondary] a[aria-selected=true]", text: "Preview"
    assert_select "nav[aria-label=Secondary] a[href=?]", post_path(@post, account: @admin.id), text: "Debug"
    assert_select "form[action=?]", post_path(@post, account: @admin.id, view: "preview")
    assert_select "input[type=hidden][name=view][value=preview]"
    assert_select "[data-controller=pick] button[aria-label='Source image']"
    assert_select "[data-controller=pick] input[type=hidden][name='post[source]']"

    get canvas_post_url(@post, account: @admin.id, scene: "v0")
    assert_response :success
  end

  test "debug is the default show view with versions lightbox group" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10, 11 ])
    attach_frame!(@post, position: 1, rule_number: 10)
    attach_frame!(@post, position: 2, rule_number: 11)
    guide_rules(:facade).update!(prompt: "Clear the facade glass.")
    guide_rules(:uniform).update!(prompt: "Dress the barber in uniform.")

    get post_url(@post, account: @admin.id)
    assert_response :success
    assert_select "ol[aria-label=Scenes]", count: 0
    assert_select "nav[aria-label=Secondary] a[aria-selected=true]", text: "Debug"
    assert_select "nav[aria-label=Secondary] a[href=?]", post_path(@post, account: @admin.id, view: "preview"), text: "Preview"
    assert_select "ol[aria-label=Versions][data-controller=gallery-lightbox] > li", 3
    assert_select "[data-gallery-lightbox-target=panel]", 3
    assert_select "button[popovertarget=?]", "post-frame-#{@post.id}-v0"
    assert_select "#post-frame-#{@post.id}-v0[popover]"
    assert_select "button[popovertarget=?]", "post-frame-#{@post.id}-v1"
    assert_select "#post-frame-#{@post.id}-v1[popover]"
    assert_match "Source — no rules applied", response.body
    assert_select "select#debug-rule-1 option[selected]", text: /#10/
    facade = guide_rules(:facade)
    uniform = guide_rules(:uniform)
    assert_select "a[href=?][target=_blank]",
      guide_chapter_path(facade.guide, facade.chapter, account: nil, anchor: facade.fragment),
      text: /#10 · Keep the facade clear/
    assert_select "a[href=?][target=_blank]",
      guide_chapter_path(uniform.guide, uniform.chapter, account: nil, anchor: uniform.fragment),
      text: /#11 · Look the part/
    assert_match "Clear the facade glass.", response.body
    assert_match "Dress the barber in uniform.", response.body
    assert_select "form[action=?]", post_path(@post, account: @admin.id)
    assert_select "input[type=hidden][name=view]", count: 0
  end

  test "studio nav lists media bank and posts" do
    get posts_url(account: @admin.id)
    assert_select "a[href=?]", media_banks_path(account: @admin.id), text: /Media bank/
    assert_select "a[href=?]", posts_path(account: @admin.id)
  end

  test "transition canvas shows vertical 50/50 split" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    get canvas_post_url(@post, account: @admin.id, scene: "transition-0")
    assert_response :success
    assert_select "[style*='clip-path: inset(0 50% 0 0)'][style*=background-image]"
    assert_select "[style*='clip-path: inset(0 0 0 50%)'][style*=background-image]"
  end

  test "uploaded video transition scene shows upload panel and accepts video" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ], transition_type: "uploaded_video")
    attach_frame!(@post, position: 1, rule_number: 10)

    get post_url(@post, account: @admin.id, view: "preview", scene: "transition-0")
    assert_response :success
    assert_select "h2", text: "Transition video"
    assert_select "form[action=?]", post_transition_path(@post, 0, account: @admin.id)

    video = fixture_file_upload("rendered.mp4", "video/mp4")
    patch post_transition_url(@post, 0, account: @admin.id), params: { video:, scene: "transition-0" }
    assert_redirected_to post_path(@post, account: @admin.id, view: "preview", scene: "transition-0")
    transition = @post.transition_at(0)
    assert transition.video?

    get post_url(@post, account: @admin.id, view: "preview", scene: "transition-0")
    assert_select "video[src]"

    delete post_transition_url(@post, 0, account: @admin.id), params: { scene: "transition-0" }
    assert_redirected_to post_path(@post, account: @admin.id, view: "preview", scene: "transition-0")
    assert_nil @post.reload.transition_at(0)
  end

  test "update saves source and ordered rules" do
    media = LibraryMedia.create!(kind: "photo", folder: Folder.bank, user: nil)
    patch post_url(@post, account: @admin.id), params: {
      post: { preset_slug: "guide-promo", source: media.id.to_s, rules: [ 12, 10 ] }
    }
    assert_redirected_to post_path(@post, account: @admin.id)
    @post.reload
    assert_equal [ 12, 10 ], @post.rules_list
    assert_equal media.id.to_s, @post.source
  end

  test "create and destroy" do
    media = LibraryMedia.create!(kind: "photo", folder: Folder.bank, user: nil)
    assert_difference -> { Post.count }, 1 do
      post posts_url(account: @admin.id), params: {
        post: { preset_slug: "guide-promo", source: media.id.to_s, rules: [ 12 ] }
      }
    end
    created = Post.order(:id).last
    assert_equal media.id.to_s, created.source
    assert_redirected_to post_path(created, account: @admin.id)

    assert_difference -> { Post.count }, -1 do
      delete post_url(created, account: @admin.id)
    end
    assert_redirected_to posts_path(account: @admin.id)
  end

  test "render enqueues job" do
    media = bank_media!
    @post.update!(source: media.id.to_s, rules: [ 10 ])
    attach_frame!(@post, position: 1, rule_number: 10)

    assert_enqueued_with(job: PostRenderJob) do
      post render_post_url(@post, account: @admin.id)
    end
    assert_redirected_to post_path(@post, account: @admin.id)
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
      media = LibraryMedia.create!(kind: "photo", folder: Folder.bank, user: nil)
      media.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "logo.png", content_type: "image/png")
      media
    end

    def attach_frame!(post, position:, rule_number:)
      frame = post.frames.create!(position:, rule_number:)
      frame.file.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "frame.png", content_type: "image/png")
      frame
    end
end
