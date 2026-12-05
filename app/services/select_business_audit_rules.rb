# frozen_string_literal: true

# One structured text LLM call: pick ~1 GuideRule per chapter for a BusinessAudit.
# No multi-turn / tool loop. Invalid or missing picks fall back to the chapter's first rule.
class SelectBusinessAuditRules
  Error = Class.new(StandardError)

  SCHEMA = {
    type: "object",
    properties: {
      selections: {
        type: "array",
        items: {
          type: "object",
          properties: {
            chapter_id: { type: "integer" },
            rule_id: { type: "integer" }
          },
          required: %w[chapter_id rule_id],
          additionalProperties: false
        }
      }
    },
    required: %w[selections],
    additionalProperties: false
  }.freeze

  INSTRUCTIONS = <<~TEXT.freeze
    You select marketing guide rules for a barbershop business audit.
    For each chapter, pick exactly one rule the shop most needs from the candidates.
    Prefer concrete, high-impact fixes that match the intake summary (photos, wishes, profile).
    Reply only with the structured selections; every chapter_id must appear once.
  TEXT

  def self.call(audit, chat: nil) = new(audit, chat:).call

  def initialize(audit, chat: nil)
    @audit = audit
    @chat = chat
  end

  def call
    guide = @audit.guide or raise Error, "No guide for vertical #{@audit.vertical_slug}"
    chapters = guide.chapters.includes(:rules).to_a
    raise Error, "Guide has no chapters" if chapters.empty?

    chapters_with_rules = chapters.select { |c| c.rules.any? }
    raise Error, "Guide has no rules" if chapters_with_rules.empty?

    payload = build_payload(chapters_with_rules)
    picked = ask_model(payload)
    resolve(chapters_with_rules, picked)
  end

  private

    def build_payload(chapters)
      {
        chapters: chapters.map { |chapter|
          {
            id: chapter.id,
            title: chapter.title,
            slug: chapter.slug,
            lede: chapter.lede.to_s.truncate(160)
          }
        },
        rules: chapters.flat_map { |chapter|
          chapter.rules.map { |rule|
            {
              id: rule.id,
              chapter_id: chapter.id,
              number: rule.number,
              title: rule.title,
              body: rule.body.to_s.truncate(280),
              tags: rule_tags(chapter, rule)
            }
          }
        },
        intake: intake_summary
      }
    end

    def rule_tags(chapter, rule)
      tags = [ chapter.slug ]
      title = rule.title.to_s.downcase
      tags << "exterior" if title.match?(/facade|exterior|window|sign|front/)
      tags << "interior" if title.match?(/interior|station|chair|floor|mirror/)
      tags << "staff" if title.match?(/uniform|staff|apron|shirt|team/)
      tags << "logo" if title.match?(/logo|brand mark/)
      tags << "marketing" if title.match?(/photo|post|instagram|reel|cut/)
      tags << "hygiene" if title.match?(/sweep|disinfect|hygiene|cape|bin/)
      tags.uniq
    end

    def intake_summary
      user = @audit.user
      inbox = Folder.inbox
      folder_counts = user.library_media.joins(:folder)
        .where(folders: { parent_id: inbox.id })
        .group("folders.slug")
        .count
      folder_counts["photobank-logo"] = user.library_media.where(folder_id: Folder.logo.id).count

      links = user.links.includes(:crawls).map { |link|
        crawl = link.crawls.select(&:done?).last
        {
          url: link.url,
          crawl: crawl && {
            status: crawl.status,
            business_name: crawl.extracted&.dig("business_name"),
            notes: [
              crawl.extracted&.dig("business_description"),
              crawl.extracted&.dig("business_hours")
            ].compact_blank.first(2)
          }
        }
      }

      {
        wishes: @audit.wishes.to_s.truncate(500),
        notes: @audit.notes.to_s.truncate(500),
        profile: {
          business_name: user.business_name,
          name: user.name,
          address: user.address,
          description: user.business_description.to_s.truncate(280),
          hours: user.business_hours.to_s.truncate(200),
          homepage_url: user.homepage_url
        }.compact_blank,
        media_folders: folder_counts,
        links:
      }
    end

    def ask_model(payload)
      chat = @chat || RubyLLM.chat.with_schema(SCHEMA).with_instructions(INSTRUCTIONS)
      reply = chat.ask(payload.to_json)
      parsed = reply.respond_to?(:parsed) ? reply.parsed : nil
      parsed = JSON.parse(reply.content.to_s) if parsed.blank? && reply.respond_to?(:content)
      Array(parsed.is_a?(Hash) ? parsed["selections"] || parsed[:selections] : nil)
    rescue RubyLLM::Error, JSON::ParserError => e
      raise Error, "Rule selection failed: #{e.message}"
    end

    def resolve(chapters, selections)
      by_chapter = selections.each_with_object({}) do |row, memo|
        chapter_id = row["chapter_id"] || row[:chapter_id]
        rule_id = row["rule_id"] || row[:rule_id]
        next if chapter_id.blank? || rule_id.blank?

        memo[chapter_id.to_i] = rule_id.to_i
      end

      chapters.map do |chapter|
        allowed = chapter.rules.index_by(&:id)
        rule_id = by_chapter[chapter.id]
        rule = allowed[rule_id] || chapter.rules.min_by(&:position)
        { chapter:, rule: }
      end
    end
end
