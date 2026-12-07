# frozen_string_literal: true

class GuideChapter < ApplicationRecord
  extend FriendlyId
  include GuideSearchable

  belongs_to :guide, inverse_of: :chapters
  has_many :rules, -> { order(:position) }, class_name: "GuideRule", dependent: :destroy, inverse_of: :chapter
  has_many :callouts, -> { order(:position) }, class_name: "GuideCallout", dependent: :destroy, inverse_of: :chapter

  friendly_id :title, use: %i[slugged scoped], scope: :guide
  def should_generate_new_friendly_id? = slug.blank?

  validates :title, presence: true
  validates :position, presence: true

  # Rules and callouts in reading order (shared position; rules win ties).
  def entries
    (rules.to_a + callouts.to_a).sort_by { |entry| [ entry.position, entry.is_a?(GuideRule) ? 0 : 1, entry.id ] }
  end

  def under_construction? = under_construction

  def previous_chapter
    guide.chapters.reverse_each.find { |chapter| chapter.position < position }
  end

  def next_chapter
    guide.chapters.find { |chapter| chapter.position > position }
  end

  private

    def guide_search_embed_attributes = %i[title lede]

    def enqueue_dependent_guide_search_embeds
      return unless saved_change_to_title?

      rules.find_each { |rule| EmbedGuideSearchDocumentJob.perform_later(rule.class.name, rule.id) }
    end
end
