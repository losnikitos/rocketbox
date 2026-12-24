# frozen_string_literal: true

# Renders a published guide as a textbook PDF (cover, chapters, rules).
# HTML is a print stylesheet; Ferrum/Chrome turns it into A4 pages.
class GuidePdf
  HANDLE = GuidePdfHelper::HANDLE
  FONT_DIR = Rails.root.join("app/assets/fonts/newsreader")
  FONT_FILES = {
    [ "normal", "newsreader-latin.woff2" ] => "U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD",
    [ "normal", "newsreader-latin-ext.woff2" ] => "U+0100-02BA, U+02BD-02C5, U+02C7-02CC, U+02CE-02D7, U+02DD-02FF, U+0304, U+0308, U+0329, U+1D00-1DBF, U+1E00-1E9F, U+1EF2-1EFF, U+2020, U+20A0-20AB, U+20AD-20C4, U+2113, U+2C60-2C7F, U+A720-A7FF",
    [ "italic", "newsreader-italic-latin.woff2" ] => "U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD",
    [ "italic", "newsreader-italic-latin-ext.woff2" ] => "U+0100-02BA, U+02BD-02C5, U+02C7-02CC, U+02CE-02D7, U+02DD-02FF, U+0304, U+0308, U+0329, U+1D00-1DBF, U+1E00-1E9F, U+1EF2-1EFF, U+2020, U+20A0-20AB, U+20AD-20C4, U+2113, U+2C60-2C7F, U+A720-A7FF"
  }.freeze

  def self.render(guide)
    Rails.cache.fetch(cache_key(guide)) { new(guide).render }
  end

  def self.html(guide)
    new(guide).html
  end

  def self.cache_key(guide)
    [
      "guide-pdf-v3",
      guide.id,
      guide.updated_at.utc.to_fs(:usec),
      guide.chapters.maximum(:updated_at)&.utc&.to_fs(:usec),
      guide.rules.maximum(:updated_at)&.utc&.to_fs(:usec),
      GuideCallout.joins(:chapter).where(guide_chapters: { guide_id: guide.id }).maximum(:updated_at)&.utc&.to_fs(:usec),
      GuideRuleExample.joins(:guide_rule).where(guide_rules: { guide_id: guide.id }).maximum(:updated_at)&.utc&.to_fs(:usec)
    ]
  end

  def self.tailwind_css
    Rails.root.join("app/assets/builds/tailwind.css").read
  end

  def self.font_face_css
    @font_face_css ||= FONT_FILES.map { |(style, filename), range|
      data = Base64.strict_encode64(FONT_DIR.join(filename).binread)
      <<~CSS
        @font-face {
          font-family: "Newsreader";
          font-style: #{style};
          font-weight: 400 700;
          font-display: block;
          src: url("data:font/woff2;base64,#{data}") format("woff2");
          unicode-range: #{range};
        }
      CSS
    }.join
  end

  def initialize(guide)
    @guide = guide
  end

  def html
    ApplicationController.render(
      template: "guides/pdf",
      layout: false,
      assigns: { guide: @guide }
    )
  end

  def render
    browser = Ferrum::Browser.new(
      timeout: 30,
      process_timeout: 30,
      browser_options: { "no-sandbox": nil }
    )
    browser.content = html
    browser.network.wait_for_idle
    browser.evaluate_async("document.fonts.ready.then(() => arguments[0]())", 15)
    browser.pdf(
      encoding: :binary,
      format: :A4,
      print_background: true,
      prefer_css_page_size: true,
      display_header_footer: false,
      margin_top: 0,
      margin_bottom: 0,
      margin_left: 0,
      margin_right: 0,
      timeout: 180
    )
  ensure
    browser&.quit
  end
end
