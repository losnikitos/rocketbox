# frozen_string_literal: true

require "test_helper"

module GuideSearch
  class QueryTest < ActiveSupport::TestCase
    setup do
      @guide = guides(:barbershop)
      @chapter = guide_chapters(:interior_and_exterior)
      @rule = guide_rules(:facade)
      @original_embed = RubyLLM.method(:embed)
      Rails.cache.clear

      # Tiny orthogonal-ish vectors: "equipment" near chairs chapter, "facade" near the facade rule.
      @vectors = {
        chapter: [ 1.0, 0.1, 0.0 ],
        rule: [ 0.1, 1.0, 0.0 ],
        equipment: [ 0.95, 0.05, 0.0 ],
        facade: [ 0.05, 0.95, 0.0 ],
        unrelated: [ 0.0, 0.0, 1.0 ]
      }

      GuideSearchDocument.create!(
        guide: @guide,
        record: @chapter,
        title: @chapter.title,
        snippet: "Chairs, mirrors, clippers and the tools of the floor.",
        content_digest: "chapter",
        embedding: @vectors[:chapter],
        embedding_model: Indexer::MODEL,
        embedded_at: Time.current
      )
      GuideSearchDocument.create!(
        guide: @guide,
        record: @rule,
        title: "#{@rule.label}: #{@rule.title}",
        snippet: @rule.body.to_s.strip,
        content_digest: "rule",
        embedding: @vectors[:rule],
        embedding_model: Indexer::MODEL,
        embedded_at: Time.current
      )
    end

    teardown do
      RubyLLM.define_singleton_method(:embed, @original_embed)
    end

    test "ranks semantically related chapters and rules above unrelated queries" do
      stub_embed(@vectors[:equipment])
      results = Query.call(guide: @guide, query: "Equipment")

      assert_equal @chapter, results.first.record
      assert results.first.score > 0.5
    end

    test "finds a rule for a close semantic query" do
      stub_embed(@vectors[:facade])
      results = Query.call(guide: @guide, query: "storefront signage")

      assert_equal @rule, results.first.record
    end

    test "falls back to keyword match when embedding fails" do
      RubyLLM.define_singleton_method(:embed) { |*_args, **_kwargs| raise RubyLLM::Error, "down" }
      results = Query.call(guide: @guide, query: "facade")

      assert_equal @rule, results.first.record
    end

    test "blank query returns no results" do
      assert_empty Query.call(guide: @guide, query: "  ")
    end

    private

      def stub_embed(vector)
        RubyLLM.define_singleton_method(:embed) do |*_args, **_kwargs|
          RubyLLM::Embedding.new(vectors: vector, model: Indexer::MODEL)
        end
      end
  end
end
