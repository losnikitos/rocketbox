# frozen_string_literal: true

class CreatePostStickers < ActiveRecord::Migration[8.1]
  def change
    create_table :post_stickers do |t|
      t.string :preset_slug, null: false
      t.string :slug, null: false
      t.string :name, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :post_stickers, [ :preset_slug, :slug ], unique: true
    add_index :post_stickers, [ :preset_slug, :position ]
  end
end
