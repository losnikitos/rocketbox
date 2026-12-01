# frozen_string_literal: true

class SeedArticleTopics < ActiveRecord::Migration[8.1]
  # First matching rule wins. Covers the ops-* Studio corpus (booking, websites, CS, quality, imagery, catalogues, trends).
  RULES = [
    [ "Booking software", /fresha|booksy|treatwell|phorest|squire|setmore|squareup-com-gb-en-appointments|glossgenius|timely|booking|salon-software|salon-best-salon|getbarbr|trimcheck|subseat|setora|whito|beauty-covered|localbrandhub/ ],
    [ "Websites", /website|wix|squarespace|yola|kintocreative|icewind|useprobook|cl42ity|launchmylocalsite|alteg-io/ ],
    [ "Hygiene & standards", /hygiene|barbicide|habia|sqa|lancaster/ ],
    [ "Trends", /haircut|hair-trends|french-crop|textured-crop|reuzel|optimahair|apetogentleman|cratecollective|gq-magazine|kevin-luchmun|buzzfade|hji-co-uk/ ],
    [ "Customer service", /complaint|consultation|client-experience|refuse-service|negative-online|code-of-conduct|hairandwellbeing|choosing-a-safe|nhbf-co-uk/ ],
    [ "Catalogues", /price-list|flyer|vistaprint|make-money|ukpos|kersivo|adobe-com.*price|how-to-create-a-price/ ],
    [ "Image rights", /pinterest|unsplash|getty|creativecommons|instagram|pinboostr|kaboompics/ ]
  ].freeze

  def up
    topics = RULES.to_h { |name, _| [ name, ArticleTopic.find_or_create_by!(name:) ] }

    Article.find_each do |article|
      next if article.topics.any?

      name = RULES.find { |_, pattern| article.slug.match?(pattern) }&.first
      next unless name

      article.topics = [ topics[name] ]
    end
  end

  def down
    ArticleTopic.find_each { |topic| topic.articles.clear }
    ArticleTopic.delete_all
  end
end
