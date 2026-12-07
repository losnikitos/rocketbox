# frozen_string_literal: true

# Refreshes one chapter/rule GuideSearchDocument when content changes.
class EmbedGuideSearchDocumentJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  def perform(record_type, record_id)
    record = record_type.constantize.find_by(id: record_id)
    return unless record

    GuideSearch::Indexer.sync!(record)
  end
end
