# frozen_string_literal: true

namespace :guide_search do
  desc "Embed (or refresh) all guide chapters and rules for semantic search. Optional GUIDE_ID=."
  task backfill: :environment do
    guide = Guide.find_by(id: ENV["GUIDE_ID"]) if ENV["GUIDE_ID"].present?
    raise "Guide #{ENV["GUIDE_ID"]} not found" if ENV["GUIDE_ID"].present? && guide.nil?

    count = GuideSearch::Indexer.backfill!(guide:)
    puts "Indexed #{count} guide search documents#{guide ? " for guide #{guide.id}" : ""}"
  end
end
