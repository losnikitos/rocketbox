# frozen_string_literal: true

# Studio verticals are code constants (Vertical); rows carry vertical_slug.
# Bank media lives in Folder.bank children named after each vertical slug.
class CreateVerticals < ActiveRecord::Migration[8.1]
  def change
    add_column :guides, :vertical_slug, :string, null: false, default: "barbershops"
    add_column :articles, :vertical_slug, :string, null: false, default: "barbershops"
    add_column :posts, :vertical_slug, :string, null: false, default: "barbershops"
    add_column :users, :studio_vertical_slug, :string

    add_index :guides, :vertical_slug
    add_index :posts, :vertical_slug
    add_index :users, :studio_vertical_slug

    remove_index :articles, :slug
    add_index :articles, [ :vertical_slug, :slug ], unique: true, name: "index_articles_on_vertical_slug_and_slug"
    add_index :articles, :slug
  end
end
