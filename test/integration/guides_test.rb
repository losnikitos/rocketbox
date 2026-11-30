# frozen_string_literal: true

require "test_helper"

class GuidesTest < ActionDispatch::IntegrationTest
  test "guides index lists published guides as covers and is linked from header and footer" do
    get guides_path

    assert_response :success
    assert_select "h1", text: "Guides"
    assert_select "a[href='#{guide_path(guides(:barbershop))}']", text: /Rocketbox Guide/
    assert_select "a[href='#{guide_path(guides(:barbershop))}']", text: /Barbershop/
    assert_select "a[href='#{guide_path(guides(:barbershop))}']", text: /Free/
    assert_select "nav[aria-label='Primary'] a[href='#{guides_path}']", text: "Guides"
    assert_select "nav[aria-label='Product'] a[href='#{guides_path}']", text: "Guides"
  end

  test "guide show is a promo page with cover, contents, and start reading" do
    guide = guides(:barbershop)
    first_chapter = guide_chapters(:visual_appeal)
    seed_character_sticker!

    get guide_path(guide)

    assert_response :success
    assert_select "h1", text: "Barbershop"
    assert_select "*", text: /Rocketbox Guide/
    assert_select "*", text: /practical handbook/
    assert_select "a[href='#{guide_chapter_path(guide, first_chapter)}'][aria-label=?]", "Start reading Barbershop"
    assert_select "a[href='#{guide_chapter_path(guide, first_chapter)}']", text: /Start reading/
    assert_select "#contents a[href='#{guide_chapter_path(guide, first_chapter)}']", text: /Visual appeal/
    assert_select "[data-guide-access='free']", text: /free to read/i
    assert_select "figure img[aria-hidden='true']"
  end

  test "chapter show lists numbered rules, important callouts, and before/after examples" do
    chapter = guide_chapters(:visual_appeal)
    rule = guide_rules(:facade)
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

    get guide_chapter_path(guides(:barbershop), chapter)

    assert_response :success
    assert_select "h1", text: "Visual appeal"
    assert_select "aside##{callout.fragment}", text: /Important/
    assert_select "aside##{callout.fragment}", text: /Glass first/
    assert_select "aside##{callout.fragment} img[aria-hidden='true']"
    assert_select "section#rule-10"
    assert_select "h2", text: "Keep the facade clear"
    assert_select "*", text: /Rule #10/
    assert_select "img[alt='Clear facade']"
    assert_select "img[alt='Sticker clutter']"
    example = rule.examples.ordered.first
    assert_select "button[popovertarget='#{example.before_fragment}-lightbox']"
    assert_select "##{example.before_fragment}-lightbox[popover]"
    assert_select "button[popovertarget='#{example.after_fragment}-lightbox']"
    assert_select "##{example.after_fragment}-lightbox[popover]"
  end

  test "chapter show offers prev/next chapter navigation" do
    guide = guides(:barbershop)
    first = guide_chapters(:visual_appeal)
    last = guide_chapters(:marketing)

    get guide_chapter_path(guide, first)

    assert_response :success
    assert_select "nav[aria-label='Chapters']"
    assert_select "nav[aria-label='Chapters'] a[href='#{guide_chapter_path(guide, last)}'][aria-label=?]", "Next chapter: Marketing"
    assert_select "nav[aria-label='Chapters'] span[aria-disabled='true']", text: /Previous/
    assert_select "nav[aria-label='Chapters'] a[aria-label=?]", "Previous chapter: Visual appeal", count: 0

    get guide_chapter_path(guide, last)

    assert_response :success
    assert_select "nav[aria-label='Chapters'] a[href='#{guide_chapter_path(guide, first)}'][aria-label=?]", "Previous chapter: Visual appeal"
    assert_select "nav[aria-label='Chapters'] span[aria-disabled='true']", text: /Next/
    assert_select "nav[aria-label='Chapters'] a[aria-label=?]", "Next chapter: Marketing", count: 0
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

