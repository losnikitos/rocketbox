# frozen_string_literal: true

# Code heuristics: map chapter/rule → user inbox folders, then vertical media bank.
# No second text LLM call in v1.
class SelectBusinessAuditBefore
  Error = Class.new(StandardError)

  # Chapter slug → preferred inbox (or photobank) folder slugs, in order.
  CHAPTER_FOLDERS = {
    "interior-and-exterior" => %w[exterior interior],
    "visual-appeal" => %w[exterior interior],
    "staff" => %w[interior customer],
    "marketing" => %w[customer misc interior],
    "hygiene" => %w[interior misc],
    "booking" => %w[business-card misc],
    "pricing" => %w[business-card exterior misc],
    "operations" => %w[interior misc]
  }.freeze

  RULE_FOLDER_HINTS = [
    [ /facade|exterior|window|sign|front|street/i, %w[exterior] ],
    [ /interior|station|chair|mirror|floor/i, %w[interior] ],
    [ /uniform|staff|apron|team|barber/i, %w[interior customer] ],
    [ /logo|brand/i, %w[logo] ],
    [ /photo|cut|post|instagram|reel|client/i, %w[customer misc] ],
    [ /card|hours|menu|price|booking/i, %w[business-card exterior misc] ],
    [ /sweep|disinfect|hygiene|cape|bin/i, %w[interior] ]
  ].freeze

  def self.call(audit_rule, used_media_ids: []) = new(audit_rule, used_media_ids:).call

  def initialize(audit_rule, used_media_ids: [])
    @audit_rule = audit_rule
    @audit = audit_rule.business_audit
    @user = @audit.user
    @rule = audit_rule.guide_rule
    @chapter = @rule.chapter
    @used_media_ids = used_media_ids.to_a.map(&:to_i)
  end

  def call
    pick_user_media || pick_bank_media ||
      raise(Error, "No before photo for rule ##{@rule.number} (#{@rule.title})")
  end

  private

    def pick_user_media
      folder_slugs.each do |slug|
        media = newest_image(@user.library_media.where(folder_id: folder_ids_for(slug)))
        return media if media
      end
      nil
    end

    def pick_bank_media
      scope = LibraryMedia.bank_for(@audit.vertical_slug)
      tag_names = bank_tag_names
      if tag_names.any?
        tagged = newest_image(scope.joins(:tags).where(tags: { name: tag_names }).distinct)
        return tagged if tagged
      end
      newest_image(scope.where(folder_id: Vertical.find(@audit.vertical_slug).bank_folder_ids))
    end

    def newest_image(scope)
      scope.with_attached_file
        .where.not(id: @used_media_ids)
        .order(created_at: :desc)
        .find { |media| media.file.attached? && media.story_image? }
    end

    def folder_ids_for(slug)
      folders = []
      inbox = Folder.inbox
      photobank = Folder.photobank

      if slug == "logo"
        folders << Folder.logo
        folders << inbox.children.find_by(slug: "logo")
      else
        folders << inbox.children.find_by(slug: slug)
        folders << photobank.children.find_by(slug: slug)
      end

      folders.compact.map(&:id).uniq
    end

    def folder_slugs
      hinted = RULE_FOLDER_HINTS.filter_map { |pattern, slugs| slugs if @rule.title.match?(pattern) || @rule.body.match?(pattern) }
      chapter_slugs = CHAPTER_FOLDERS[@chapter.slug].to_a
      (hinted.flatten + chapter_slugs + %w[exterior interior misc customer]).uniq
    end

    def bank_tag_names
      names = %w[barbershop storefront]
      title = @rule.title.to_s.downcase
      names << "storefront" if title.match?(/facade|exterior|sign|window/)
      names
    end
end
