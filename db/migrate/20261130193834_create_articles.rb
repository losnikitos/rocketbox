# frozen_string_literal: true

class CreateArticles < ActiveRecord::Migration[8.1]
  def change
    create_table :articles do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :summary, null: false, default: ""
      t.text :body, null: false, default: ""
      t.string :source_url

      t.timestamps
    end
    add_index :articles, :slug, unique: true
  end
end
