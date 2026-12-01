# frozen_string_literal: true

class CreateArticleTopics < ActiveRecord::Migration[8.1]
  def change
    create_table :article_topics do |t|
      t.string :name, null: false
      t.timestamps
    end
    add_index :article_topics, :name, unique: true

    create_join_table :articles, :article_topics do |t|
      t.index %i[article_id article_topic_id], unique: true, name: "index_articles_article_topics_uniqueness"
      t.index :article_topic_id
    end
    add_foreign_key :article_topics_articles, :articles, on_delete: :cascade
    add_foreign_key :article_topics_articles, :article_topics, on_delete: :cascade
  end
end
