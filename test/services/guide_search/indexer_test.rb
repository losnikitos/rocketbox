# frozen_string_literal: true

require "test_helper"

module GuideSearch
  class IndexerTest < ActiveSupport::TestCase
    setup do
      @rule = guide_rules(:facade)
      @original_embed = RubyLLM.method(:embed)
      RubyLLM.define_singleton_method(:embed) do |text, **_|
        # Deterministic pseudo-embedding from text length so refresh detects digest changes.
        dim = [ text.to_s.length % 7, 1.0, 0.25 ]
        RubyLLM::Embedding.new(vectors: dim, model: Indexer::MODEL)
      end
    end

    teardown { RubyLLM.define_singleton_method(:embed, @original_embed) }

    test "creates a search document for a rule" do
      doc = Indexer.sync!(@rule)

      assert_equal @rule, doc.record
      assert_equal @rule.guide, doc.guide
      assert_includes doc.title, @rule.title
      assert_equal 3, doc.vector.size
      assert_equal Indexer::MODEL, doc.embedding_model
    end

    test "skips re-embed when content digest is unchanged" do
      first = Indexer.sync!(@rule)
      calls = 0
      RubyLLM.define_singleton_method(:embed) do |*_args, **_kwargs|
        calls += 1
        RubyLLM::Embedding.new(vectors: [ 0, 1, 0 ], model: Indexer::MODEL)
      end

      second = Indexer.sync!(@rule)

      assert_equal 0, calls
      assert_equal first.id, second.id
      assert_equal first.content_digest, second.content_digest
    end

    test "re-embeds when body changes" do
      Indexer.sync!(@rule)
      @rule.update_columns(body: "#{@rule.body}\nExtra chair mirrors.")
      doc = Indexer.sync!(@rule.reload)

      assert_includes Indexer.new(@rule).embed_text, "Extra chair mirrors"
      assert doc.embedding.present?
    end
  end
end
