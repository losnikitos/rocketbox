# frozen_string_literal: true

# Overlay template defined in code (ERB + Tailwind under app/views/accounts/layers/templates),
# rendered to a transparent PNG to compose SMM posts with.
class Layer
  Field = Data.define(:name, :label, :type, :default) do
    def value(raw)
      raw = raw.is_a?(String) ? raw.presence : nil
      raw = (Date.iso8601(raw) rescue nil) if raw && type == :date
      raw = raw[/\A#\h{6}\z/] if raw && type == :color
      raw = raw[%r{\A(https://|data:image/)\S+\z}] if raw && type == :url
      raw || (default.respond_to?(:call) ? default.call : default)
    end
  end

  attr_reader :slug, :name, :size, :fields

  def initialize(slug:, name:, size:, fields:)
    @slug, @name, @size, @fields = slug, name, size, fields
  end

  ALL = [
    new(slug: "fully-booked", name: "Fully booked", size: [ 1080, 1920 ], fields: [
      Field.new(:headline, "Text", :text, "Fully Booked"),
      Field.new(:date, "Date", :date, -> { Date.tomorrow })
    ]),
    new(slug: "fully-booked-color", name: "Fully booked (color)", size: [ 1080, 1920 ], fields: [
      Field.new(:headline, "Text", :text, "Fully Booked"),
      Field.new(:caption, "Caption", :text, "Thanks for keeping us busy"),
      Field.new(:date, "Date", :date, -> { Date.current }),
      Field.new(:accent, "Accent", :color, "#ebcb9f"),
      Field.new(:panel, "Panel", :color, "#18181b")
    ]),
    new(slug: "daily", name: "Daily", size: [ 1080, 1920 ], fields: [
      Field.new(:time, "Time", :text, "09:45"),
      Field.new(:caption, "Caption", :text, "first clients")
    ]),
    new(slug: "review", name: "Review", size: [ 1080, 1920 ], fields: [
      Field.new(:text, "Review", :text, "Friendly, fast, and exactly what I asked for. Already booked my next visit."),
      Field.new(:name, "Customer", :text, "Alex M."),
      Field.new(:photo, "Photo URL", :url, nil)
    ]),
    new(slug: "calendar", name: "Calendar", size: [ 1080, 1920 ], fields: [
      Field.new(:headline, "Text", :text, "Book your slot"),
      Field.new(:date, "Start date", :date, -> { Date.current }),
      Field.new(:accent, "Accent", :color, "#ebcb9f")
    ]),
    new(slug: "welcome", name: "Welcome", size: [ 1080, 1920 ], fields: [
      Field.new(:line1, "Line 1", :text, "Welcome"),
      Field.new(:line2, "Line 2", :text, "To"),
      Field.new(:line3, "Line 3", :text, "Wick Lane"),
      Field.new(:line4, "Line 4", :text, "Barbershop")
    ]),
    new(slug: "caption", name: "Caption", size: [ 1080, 1920 ], fields: [
      Field.new(:line1, "Line 1 (serif)", :text, "The"),
      Field.new(:line2, "Line 2 (sans)", :text, "results")
    ]),
    new(slug: "text", name: "Text", size: [ 1080, 1920 ], fields: [
      Field.new(:text, "Text", :text, "The salon")
    ])
  ].freeze

  def self.find(slug) = ALL.find { it.slug == slug } || raise(ActiveRecord::RecordNotFound)

  def self.screenshot(html, size:)
    with_browser(html, size:) { |browser| capture_png(browser) }
  end

  def self.screenshot_url(url, size:)
    with_browser(url:, size:) { |browser| capture_png(browser) }
  end

  # Drive the same Stimulus scene animation used by Studio Preview.
  def self.screenshot_timeline(url, size:, duration:, fps:)
    frames = (duration * fps).round
    with_browser(url:, size:) do |browser|
      error = browser.evaluate_async(<<~JS, 20)
        if (!window.sceneAnimationReady) throw new Error("Canvas animation did not initialize");
        window.sceneAnimationReady.then(arguments[0]);
      JS
      raise "Canvas animation failed: #{error}" if error

      Array.new(frames) do |i|
        browser.evaluate("window.sceneAnimation.seek(#{i / fps.to_f})")
        capture_png(browser)
      end
    end
  end

  def self.with_browser(html = nil, url: nil, size:)
    # ponytail: boots a fresh Chrome per render (~1s); keep a long-lived browser if renders become frequent.
    browser = Ferrum::Browser.new(browser_options: { "no-sandbox": nil })
    browser.set_viewport(width: size.first, height: size.last, scale_factor: 1)
    if url
      browser.go_to(url)
      raise "Canvas request failed: #{browser.network.status}" unless browser.network.status == 200
    else
      browser.content = html
    end
    browser.network.wait_for_idle
    # Web fonts only start downloading once layout needs them, after the network goes idle; reading offsetHeight
    # forces that layout. Raises rather than shoot fallback fonts if they take over 10s.
    browser.evaluate_async("document.body.offsetHeight; document.fonts.ready.then(() => arguments[0]())", 10)
    yield browser
  ensure
    browser&.quit
  end
  private_class_method :with_browser

  def self.capture_png(browser)
    browser.screenshot(format: "png", encoding: :binary, background_color: Ferrum::RGBA.new(0, 0, 0, 0.0))
  end
  private_class_method :capture_png

  def to_param = slug

  def template = "accounts/layers/templates/#{slug.underscore}"

  # The fields' values, plus `step`: which cut of a reel it's over (nil elsewhere), for layers that change across cuts.
  def values(params = {})
    fields.to_h { [ it.name, it.value(params[it.name]) ] }.merge(step: Integer(params[:step], exception: false))
  end
end
