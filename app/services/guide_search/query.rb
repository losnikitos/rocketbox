# frozen_string_literal: true

module GuideSearch
  # Semantic (+ light keyword boost) search over a guide's embedded chapters and rules.
  class Query
    Result = Data.define(:document, :score, :url_fragment) do
      def kind = document.kind
      def title = document.title
      def snippet = document.snippet
      def record = document.record
    end

    DEFAULT_LIMIT = 8
    SUGGESTION_LIMIT = 6
    MIN_SCORE = 0.18

    def self.call(guide:, query:, limit: DEFAULT_LIMIT) = new(guide:, query:, limit:).call

    def initialize(guide:, query:, limit: DEFAULT_LIMIT)
      @guide = guide
      @query = query.to_s.strip
      @limit = limit
    end

    def call
      return [] if @query.blank?

      docs = GuideSearchDocument.for_guide(@guide).includes(:record).to_a
      return keyword_only(docs) if docs.empty?

      query_vector = embed_query
      return keyword_only(docs) if query_vector.blank?

      docs.filter_map { |doc| scored(doc, query_vector) }
        .select { |result| result.score >= MIN_SCORE }
        .sort_by { |result| -result.score }
        .first(@limit)
    end

    private

      def scored(doc, query_vector)
        semantic = doc.cosine_similarity(query_vector)
        score = semantic + keyword_boost(doc)
        Result.new(document: doc, score:, url_fragment: fragment_for(doc))
      end

      def keyword_only(docs)
        docs.filter_map { |doc|
          boost = keyword_boost(doc)
          next if boost <= 0

          Result.new(document: doc, score: boost, url_fragment: fragment_for(doc))
        }.sort_by { |result| -result.score }.first(@limit)
      end

      def keyword_boost(doc)
        hay = "#{doc.title} #{doc.snippet}".downcase
        q = @query.downcase
        return 0.25 if hay.include?(q)

        words = q.split(/\W+/).reject { |w| w.length < 2 }
        return 0.0 if words.empty?

        hits = words.count { |word| hay.include?(word) }
        return 0.0 if hits.zero?

        0.12 * hits / words.size
      end

      def fragment_for(doc)
        record = doc.record
        case record
        when GuideRule then record.fragment
        else nil
        end
      end

      def embed_query
        cache_key = [
          "guide_search/query_embedding",
          Indexer::MODEL,
          Digest::SHA256.hexdigest(@query.downcase)
        ]
        Rails.cache.fetch(cache_key, expires_in: 15.minutes) do
          result = RubyLLM.embed(
            @query,
            model: Indexer::MODEL,
            provider: Indexer::PROVIDER,
            assume_model_exists: true
          )
          Array(result.vectors).map(&:to_f)
        end
      rescue RubyLLM::Error => e
        Rails.logger.warn("[GuideSearch::Query] embed failed: #{e.message}")
        nil
      end
  end
end
