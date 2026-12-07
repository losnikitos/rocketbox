# frozen_string_literal: true

# Chapters and rules enqueue embedding refresh when searchable text changes.
module GuideSearchable
  extend ActiveSupport::Concern

  included do
    has_one :search_document, class_name: "GuideSearchDocument", as: :record, dependent: :destroy
    after_commit :enqueue_guide_search_embed, on: %i[create update]
  end

  private

    def enqueue_guide_search_embed
      return unless guide_search_embed_needed?

      EmbedGuideSearchDocumentJob.perform_later(self.class.name, id)
      enqueue_dependent_guide_search_embeds
    end

    def guide_search_embed_needed?
      previously_new_record? || guide_search_embed_attributes.any? { |attr| saved_change_to_attribute?(attr) }
    end

    def enqueue_dependent_guide_search_embeds
      # no-op; chapters override to re-embed rules when the chapter title changes
    end
end
