# frozen_string_literal: true

require "test_helper"

class GuidesTest < ActionDispatch::IntegrationTest
  test "vertical guides index redirects to the vertical hub" do
    get vertical_guides_path("barbershops")

    assert_redirected_to "/barbershops"
    assert_equal 301, response.status
  end

  test "vertical hub shows that vertical's published guide cover" do
    get vertical_path("barbershops")

    assert_response :success
    assert_select "#guide-heading", text: "Guide"
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}']", text: /Rocketbox Guide/
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}']", text: /Barbershop/
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}']", text: /Free/
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:barbershop))}'] figure.bg-teal-800"
    assert_select "a[href='#{vertical_guide_path("barbershops", guides(:language_school))}']", count: 0
    assert_no_match(/group-hover:rotate/, response.body)
    assert_select "nav[aria-label='Primary'] a[href='#{vertical_guides_path("barbershops")}']", count: 0
    assert_select "nav[aria-label='Product'] a", text: "Guides", count: 0
  end

  test "legacy /guides index redirects to default vertical hub" do
    get "/guides"

    assert_redirected_to "/barbershops"
    assert_equal 301, response.status
  end

  test "legacy /guides/:slug redirects to vertical path" do
    get "/guides/barbershop"

    assert_redirected_to "/barbershops/guides/barbershop"
    assert_equal 301, response.status
  end

  test "legacy chapter URL redirects to vertical path" do
    chapter = guide_chapters(:interior_and_exterior)

    get "/guides/barbershop/#{chapter.slug}"

    assert_redirected_to "/barbershops/guides/barbershop/#{chapter.slug}"
    assert_equal 301, response.status
  end

  test "legacy markdown URL redirects to vertical path" do
    get "/guides/barbershop.md"

    assert_redirected_to "/barbershops/guides/barbershop.md"
    assert_equal 301, response.status
  end

  test "guide show is a promo page with cover, contents, and start reading" do
    guide = guides(:barbershop)
    first_chapter = guide_chapters(:interior_and_exterior)
    seed_character_sticker!

    get vertical_guide_path("barbershops", guide)

    assert_response :success
    assert_select "h1", text: "Barbershop"
    assert_select "*", text: /Rocketbox Guide/
    assert_select "*", text: /practical handbook/
    assert_select "a[href='#{vertical_guide_chapter_path("barbershops", guide, first_chapter)}'][aria-label=?]", "Start reading Barbershop"
    assert_select "a[href='#{vertical_guide_chapter_path("barbershops", guide, first_chapter)}']", text: /Start reading/
    assert_select "a[href='#{vertical_guide_path("barbershops", guide, format: :pdf)}']", text: "Download PDF"
    assert_select "#contents a[href='#{vertical_guide_chapter_path("barbershops", guide, first_chapter)}']", text: /Interior and exterior/
    assert_select "[data-guide-access='free']", text: /free to read/i
    assert_select "figure img[aria-hidden='true']"
  end

  test "wrong vertical for a guide redirects to that vertical's hub" do
    get vertical_guide_path("language-schools", guides(:barbershop))

    assert_redirected_to vertical_path("language-schools")
  end

  test "chapter show lists numbered rules, important callouts, and before/after examples" do
    guide = guides(:barbershop)
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.update!(prompt: "Clear the facade glass.", priority: 3, money_cost: 1, time_cost: 2)
    callout = chapter.callouts.create!(
      kind: "important",
      title: "Glass first",
      body: "Walk-ins judge the glass.",
      position: 0
    )
    seed_character_sticker!
    rule.examples.destroy_all
    rule.examples.create!(
      before_description: "Sticker clutter",
      after_description: "Clear facade",
      before_image: { io: file_fixture("logo.png").open, filename: "cluttered.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "clean.png", content_type: "image/png" }
    )

    get vertical_guide_chapter_path("barbershops", guide, chapter)

    assert_response :success
    assert_select "nav[aria-label='Breadcrumb'] a[href='#{vertical_path("barbershops")}']", text: "Guides"
    assert_select "nav[aria-label='Breadcrumb'] a[href='#{vertical_guide_path("barbershops", guide)}']", text: "Barbershop"
    assert_select "nav[aria-label='Breadcrumb'] span[aria-current='page']", text: "Interior and exterior"
    assert_select "nav[aria-label='Breadcrumb']", text: /\bChapter\b/, count: 0
    assert_select "span", text: "Free", count: 0
    assert_select "h1", text: "Interior and exterior"
    assert_select "nav[aria-label='Contents'] details:not([open]) > summary.rb-btn-ghost", text: /Contents/
    assert_match(/\bgroup\/toc lg:hidden\b/, response.body)
    assert_select "nav[aria-label='Contents'] div.hidden > p", text: "Contents"
    assert_match(/\bhidden lg:block\b/, response.body)
    assert_match(/\blg:sticky lg:top-8 lg:max-h-\[calc\(100vh-4rem\)\] lg:self-start lg:overflow-y-auto\b/, response.body)
    assert_select "nav[aria-label='Contents'] a[href=?]", vertical_guide_chapter_path("barbershops", guide, chapter), text: /Interior and exterior/
    assert_select "nav[aria-label='Contents'] a[href*='#rule-']", count: 0
    assert_select "nav[aria-label='Contents']", text: /Keep the facade clear/, count: 0
    assert_select "aside##{callout.fragment}", text: /Important/
    assert_select "aside##{callout.fragment}", text: /Glass first/
    assert_select "aside##{callout.fragment} img[aria-hidden='true']"
    assert_select "section##{rule.fragment}"
    assert_select "##{rule.number_fragment}"
    assert_select "h2", text: "Keep the facade clear"
    assert_select "*", text: /Rule #10/
    assert_select "[data-guide-rule-dimensions] [aria-label='Priority: 3 of 3']"
    assert_select "aside[data-guide-rule-cost-time][aria-label='Cost and time']"
    assert_select "aside[data-guide-rule-cost-time] dt", text: "Cost"
    assert_select "aside[data-guide-rule-cost-time] dt", text: "Time"
    assert_select "aside[data-guide-rule-cost-time] [aria-label='Money cost: 1 of 3']"
    assert_select "aside[data-guide-rule-cost-time] [aria-label='Time cost: 2 of 3']"
    assert_select "details[data-guide-rule-cost-time] > summary", text: /Cost & time/
    assert_match(/\bgroup\/cost\b/, response.body)
    assert_match(/\bmt-6 lg:hidden\b/, response.body)
    assert_match(/\blg:mt-0 lg:block\b/, response.body)
    assert_select "details[data-guide-rule-cost-time] [aria-label='Money cost: 1 of 3']"
    assert_select "details[data-guide-rule-cost-time] [aria-label='Time cost: 2 of 3']"
    assert_select "[data-guide-rule-dimensions] [aria-label^='Money cost']", count: 0
    assert_select "[data-guide-rule-dimensions] [aria-label^='Time cost']", count: 0
    assert_select "img[alt='Clear facade']"
    assert_select "img[alt='Sticker clutter']"
    example = rule.examples.ordered.first
    assert_select "##{example.fragment}" do |nodes|
      classes = nodes.first["class"]
      assert_includes classes, "snap-x"
      assert_includes classes, "snap-mandatory"
      assert_includes classes, "overflow-x-auto"
      assert_includes classes, "sm:grid"
      assert_includes classes, "sm:grid-cols-2"
      assert_includes classes, "sm:snap-none"
      assert_not_includes classes, "pr-[20%]"
    end
    assert_select "##{example.before_fragment}" do |nodes|
      classes = nodes.first["class"]
      assert_includes classes, "w-[90%]"
      assert_includes classes, "shrink-0"
      assert_includes classes, "snap-start"
      assert_includes classes, "sm:w-auto"
      assert_includes classes, "sm:snap-align-none"
    end
    assert_select "##{example.after_fragment}" do |nodes|
      classes = nodes.first["class"]
      assert_includes classes, "w-[90%]"
      assert_includes classes, "snap-end"
    end
    assert_select "##{example.before_fragment} a.min-h-12"
    assert_select "##{example.after_fragment} a.min-h-12"
    assert_select "button[popovertarget='#{example.before_fragment}-lightbox']"
    assert_select "##{example.before_fragment}-lightbox[popover]"
    assert_select "button[popovertarget='#{example.after_fragment}-lightbox']"
    assert_select "##{example.after_fragment}-lightbox[popover]"
    assert_match(/aspect-3\/4/, response.body)
    assert_select "[id^=guide-rule-admin-links-#{rule.id}-]", count: 0
    assert_select "*", text: /Clear the facade glass/, count: 0

    sign_in_as(users(:admin_user))
    get vertical_guide_chapter_path("barbershops", guides(:barbershop), chapter)

    assert_response :success
    assert_select "[id^=guide-rule-admin-links-#{rule.id}-]", text: /Clear the facade glass/
    assert_select "[id^=guide-rule-admin-links-#{rule.id}-] a[href=?]", admin_guide_rule_path(rule), text: /Admin/
  end

  test "chapter show omits blank rule dimensions" do
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.update!(priority: nil, money_cost: nil, time_cost: nil)

    get vertical_guide_chapter_path("barbershops", guides(:barbershop), chapter)

    assert_response :success
    assert_select "section##{rule.fragment}"
    assert_select "##{rule.number_fragment}"
    assert_select "[data-guide-rule-dimensions]", count: 0
    assert_select "[data-guide-rule-cost-time]", count: 0
  end

  test "under-construction chapter shows hazard callout and WIP mark in contents" do
    guide = guides(:barbershop)
    chapter = guide.chapters.create!(
      title: "Retention",
      slug: "retention",
      lede: "Keep clients coming back.",
      position: 99,
      under_construction: true
    )

    get vertical_guide_path("barbershops", guide)
    assert_response :success
    assert_select "#contents", text: /Retention/
    assert_select "#contents", text: /Under construction/
    assert_select "#contents", text: /WIP/

    get vertical_guide_chapter_path("barbershops", guide, chapter)
    assert_response :success
    assert_select "aside[aria-label='Under construction']", text: /planned — not ready yet/i
    assert_select "nav[aria-label='Contents']", text: /WIP/
  end

  test "phone-framed examples wrap images in the shared phone shell" do
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.examples.destroy_all
    example = rule.examples.create!(
      frame: "phone",
      before_description: "Empty profile",
      after_description: "Active Stories ring",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    get vertical_guide_chapter_path("barbershops", guides(:barbershop), chapter)

    assert_response :success
    assert_match(/aspect-\[9\/19\.5\]/, response.body)
    assert_no_match(/aspect-3\/4/, response.body)
    assert_select "img[alt='Empty profile']"
    assert_select "img[alt='Active Stories ring']"
    assert_select "##{example.fragment}"
  end

  test "html Instagram examples render ERB mocks inside the phone shell" do
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.examples.destroy_all
    example = rule.examples.create!(
      kind: "html",
      template: "r101",
      before_description: "DM for prices only",
      after_description: "Address, hours, book link"
    )

    get vertical_guide_chapter_path("barbershops", guides(:barbershop), chapter)

    assert_response :success
    assert_match(/aspect-\[9\/19\.5\]/, response.body)
    assert_select "##{example.fragment}"
    assert_match(/DM for prices only/, response.body)
    assert_match(/book\.peckhamcuts\.uk/, response.body)
    assert_match(/peckhamcuts\.uk/, response.body)
    assert_select "img[alt='DM for prices only']", count: 0
  end

  test "chapter show offers prev/next chapter navigation" do
    guide = guides(:barbershop)
    first = guide_chapters(:interior_and_exterior)
    staff = guide_chapters(:staff)
    last = guide_chapters(:marketing)

    get vertical_guide_chapter_path("barbershops", guide, first)

    assert_response :success
    assert_select "nav[aria-label='Chapters']"
    assert_select "nav[aria-label='Chapters'] a[href='#{vertical_guide_chapter_path("barbershops", guide, staff)}'][aria-label=?]", "Next chapter: Staff"
    assert_select "nav[aria-label='Chapters'] span[aria-disabled='true']", text: /Previous/
    assert_select "nav[aria-label='Chapters'] a[aria-label=?]", "Previous chapter: Interior and exterior", count: 0

    get vertical_guide_chapter_path("barbershops", guide, last)

    assert_response :success
    assert_select "nav[aria-label='Chapters'] a[href='#{vertical_guide_chapter_path("barbershops", guide, staff)}'][aria-label=?]", "Previous chapter: Staff"
    assert_select "nav[aria-label='Chapters'] span[aria-disabled='true']", text: /Next/
    assert_select "nav[aria-label='Chapters'] a[aria-label=?]", "Next chapter: Marketing", count: 0
  end

  test "guide PDF is public" do
    Ferrum::Browser.new.quit rescue skip("Chrome not available")

    guide = guides(:barbershop)
    get vertical_guide_path("barbershops", guide, format: :pdf)

    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert response.body.start_with?("%PDF")
    assert_match(/filename="?#{guide.slug}-guide\.pdf"?/, response.headers["Content-Disposition"].to_s)
  end

  test "wrong vertical for a guide PDF redirects to that vertical's hub" do
    get vertical_guide_path("language-schools", guides(:barbershop), format: :pdf)

    assert_redirected_to vertical_path("language-schools")
  end

  test "guide Markdown is public and lists chapters rules prompts examples" do
    guide = guides(:barbershop)
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.update!(prompt: "Clear the facade glass.", priority: 2, money_cost: 3, time_cost: 1)
    rule.examples.create!(
      before_description: "Sticker clutter",
      after_description: "Clear facade",
      before_image: { io: file_fixture("logo.png").open, filename: "before.png", content_type: "image/png" },
      after_image: { io: file_fixture("logo.png").open, filename: "after.png", content_type: "image/png" }
    )

    get vertical_guide_url("barbershops", guide, format: :md)
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "# Guide: #{guide.title}"
    assert_includes response.body, "PDF: #{vertical_guide_url("barbershops", guide, format: :pdf)}"
    assert_includes response.body, "Slug: `#{guide.slug}`"
    assert_includes response.body, "Vertical: `barbershops`"
    assert_includes response.body, "## Chapter 1 — #{chapter.title}"
    assert_includes response.body, "### Rule ##{rule.number} — #{rule.title}"
    assert_includes response.body, "Priority: ★★"
    assert_includes response.body, "Money cost: $$$"
    assert_includes response.body, "Time cost: 1 clock"
    assert_includes response.body, "Clear the facade glass."
    assert_includes response.body, "One sign on the facade."
    assert_includes response.body, "Sticker clutter"
    assert_includes response.body, "Clear facade"
    assert_includes response.body, "before.png"
    assert_includes response.body, "after.png"
    assert_includes response.body, "docs/PRESET.md"
    assert_match %r{/rails/active_storage/}, response.body
  end

  test "chapter show links a rule checklist PDF" do
    guide = guides(:barbershop)
    chapter = guide_chapters(:interior_and_exterior)
    rule = guide_rules(:facade)
    rule.pdf.attach(
      io: StringIO.new("%PDF-1.4\n%\n"),
      filename: "Before the first client.pdf",
      content_type: "application/pdf"
    )

    get vertical_guide_chapter_path("barbershops", guide, chapter)

    assert_response :success
    assert_select "a[href=?]", rails_blob_path(rule.pdf, disposition: "attachment"), text: "Download Before the first client"

    get vertical_guide_url("barbershops", guide, format: :md)

    assert_response :success
    assert_includes response.body, "Checklist: [Before the first client.pdf]"
  end

  private

    def seed_character_sticker!
      PostSticker.ensure_seeded!(
        preset_slug: "guide-promo",
        slug: "character",
        name: "Barber tips character",
        position: 3,
        filename: "character.png"
      )
    end
end
