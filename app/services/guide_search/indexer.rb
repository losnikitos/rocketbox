# frozen_string_literal: true

module GuideSearch
  # Builds / refreshes GuideSearchDocument embeddings via RubyLLM.embed.
  class Indexer
    MODEL = "text-embedding-3-small"
    PROVIDER = :openai

    def self.sync!(record) = new(record).sync!
    def self.backfill!(guide: nil)
      guides = guide ? Guide.where(id: guide.id) : Guide.all
      count = 0
      guides.find_each do |g|
        g.chapters.find_each { |chapter| sync!(chapter); count += 1 }
        g.rules.find_each { |rule| sync!(rule); count += 1 }
      end
      count
    end

    def initialize(record)
      @record = record
    end

    def sync!
      text = embed_text
      digest = Digest::SHA256.hexdigest(text)
      doc = GuideSearchDocument.find_or_initialize_by(record: @record)
      if doc.persisted? && doc.content_digest == digest && doc.embedding.present? && doc.embedding_model == MODEL
        return doc
      end

      vectors = embed(text)
      doc.assign_attributes(
        guide_id: guide.id,
        title: title_for,
        snippet: snippet_for,
        content_digest: digest,
        embedding: vectors,
        embedding_model: MODEL,
        embedded_at: Time.current
      )
      doc.save!
      doc
    end

    def embed_text
      case @record
      when GuideChapter
        [
          "Guide chapter: #{@record.title}",
          @record.lede.presence,
          ("Rules: #{@record.rules.map(&:title).join("; ")}" if @record.rules.any?)
        ].compact.join("\n")
      when GuideRule
        [
          "Guide rule ##{@record.number}: #{@record.title}",
          ("Chapter: #{@record.chapter.title}" if @record.chapter),
          @record.body.to_s.strip.presence
        ].compact.join("\n")
      else
        raise ArgumentError, "Unsupported record #{@record.class}"
      end
    end

    private

      def guide
        @guide ||= case @record
        when GuideChapter, GuideRule then @record.guide
        else raise ArgumentError, "Unsupported record #{@record.class}"
        end
      end

      def title_for
        case @record
        when GuideChapter then @record.title
        when GuideRule then "#{@record.label}: #{@record.title}"
        end
      end

      def snippet_for
        case @record
        when GuideChapter
          @record.lede.to_s.strip.presence || @record.rules.map(&:title).first(3).join(" · ")
        when GuideRule
          @record.body.to_s.gsub(/\s+/, " ").strip.truncate(180)
        end.to_s
      end

      def embed(text)
        result = RubyLLM.embed(
          text,
          model: MODEL,
          provider: PROVIDER,
          assume_model_exists: true
        )
        Array(result.vectors).map(&:to_f)
      end
  end
end
