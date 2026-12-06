# frozen_string_literal: true

require "test_helper"

class LayerTest < ActiveSupport::TestCase
  class CanvasBrowser
    attr_reader :events
    attr_accessor :status, :animation_error

    def initialize
      @events = []
      @status = 200
    end

    def set_viewport(**) = nil
    def go_to(url) = @events << [ :visit, url ]
    def network = self
    def wait_for_idle = nil
    def quit = @events << :quit
    def evaluate(script) = @events << script
    def evaluate_async(script, _timeout)
      @events << script
      animation_error if script.include?("sceneAnimationReady")
    end
    def screenshot(**)
      @events << :capture
      "png"
    end
  end

  test "timeline visits Rails, waits for readiness, seeks every frame and closes Chrome" do
    browser = CanvasBrowser.new
    with_browser_stub(browser) do
      frames = Layer.screenshot_timeline("http://localhost:3003/canvas", size: [ 100, 200 ], duration: 1, fps: 3)
      assert_equal [ "png" ] * 3, frames
    end
    assert_equal [ :visit, "http://localhost:3003/canvas" ], browser.events.first
    assert_includes browser.events[2], "sceneAnimationReady"
    assert_equal [ "window.sceneAnimation.seek(0.0)", :capture,
      "window.sceneAnimation.seek(0.3333333333333333)", :capture,
      "window.sceneAnimation.seek(0.6666666666666666)", :capture ], browser.events[3..-2]
    assert_equal :quit, browser.events.last
  end

  test "failed canvas requests and animation initialization never capture frames" do
    browser = CanvasBrowser.new
    browser.status = 404
    with_browser_stub(browser) do
      error = assert_raises(RuntimeError) { Layer.screenshot_url("http://localhost/missing", size: [ 100, 200 ]) }
      assert_match "Canvas request failed: 404", error.message
    end
    assert_not_includes browser.events, :capture
    assert_equal :quit, browser.events.last

    browser = CanvasBrowser.new
    browser.animation_error = "Star burst failed to load"
    with_browser_stub(browser) do
      error = assert_raises(RuntimeError) do
        Layer.screenshot_timeline("http://localhost/canvas", size: [ 100, 200 ], duration: 1, fps: 3)
      end
      assert_match "Canvas animation failed: Star burst failed to load", error.message
    end
    assert_not_includes browser.events, :capture
    assert_equal :quit, browser.events.last
  end

  private

    def with_browser_stub(browser)
      Ferrum::Browser.singleton_class.alias_method :new_original, :new
      Ferrum::Browser.define_singleton_method(:new) { |**| browser }
      yield
    ensure
      Ferrum::Browser.singleton_class.alias_method :new, :new_original
      Ferrum::Browser.singleton_class.remove_method :new_original
    end
end
