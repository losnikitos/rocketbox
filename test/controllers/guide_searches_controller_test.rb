# frozen_string_literal: true

require "test_helper"

class GuideSearchesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @guide = guides(:barbershop)
    @chapter = guide_chapters(:interior_and_exterior)
    @rule = guide_rules(:facade)
    @original_embed = RubyLLM.method(:embed)

    GuideSearchDocument.create!(
      guide: @guide,
      record: @chapter,
      title: @chapter.title,
      snippet: @chapter.lede,
      content_digest: "c",
      embedding: [ 1.0, 0.0 ],
      embedding_model: GuideSearch::Indexer::MODEL,
      embedded_at: Time.current
    )
    GuideSearchDocument.create!(
      guide: @guide,
      record: @rule,
      title: "#{@rule.label}: #{@rule.title}",
      snippet: "One sign on the facade.",
      content_digest: "r",
      embedding: [ 0.0, 1.0 ],
      embedding_model: GuideSearch::Indexer::MODEL,
      embedded_at: Time.current
    )

    RubyLLM.define_singleton_method(:embed) do |*_args, **_kwargs|
      RubyLLM::Embedding.new(vectors: [ 0.1, 0.9 ], model: GuideSearch::Indexer::MODEL)
    end
  end

  teardown { RubyLLM.define_singleton_method(:embed, @original_embed) }

  test "show lists semantic results" do
    get vertical_guide_search_path("barbershops", @guide), params: { q: "facade" }

    assert_response :success
    assert_select "h1", text: /Search the guide/
    assert_match @rule.title, response.body
  end

  test "suggestions returns json hits" do
    get vertical_guide_search_suggestions_path("barbershops", @guide),
      params: { q: "facade" },
      as: :json

    assert_response :success
    payload = response.parsed_body
    assert_equal "facade", payload["query"]
    assert payload["results"].any? { |row| row["kind"] == "rule" && row["title"].include?(@rule.title) }
    assert payload["results"].first["url"].present?
  end

  test "guide promo page includes the search box" do
    get vertical_guide_path("barbershops", @guide)

    assert_response :success
    assert_select "[data-controller='guide-search']"
    assert_select "input[name='q']"
  end
end
