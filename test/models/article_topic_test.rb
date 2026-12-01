# frozen_string_literal: true

require "test_helper"

class ArticleTopicTest < ActiveSupport::TestCase
  test "name is unique case-insensitively" do
    dup = ArticleTopic.new(name: article_topics(:booking_software).name.upcase)
    assert_not dup.valid?
    assert_includes dup.errors[:name], "has already been taken"
  end

  test "articles can have topics" do
    article = articles(:fresha_pricing)
    topic = article_topics(:booking_software)
    assert_includes article.topics, topic
    assert_includes topic.articles, article
  end
end
