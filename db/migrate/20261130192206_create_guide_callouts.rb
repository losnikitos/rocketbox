# frozen_string_literal: true

class CreateGuideCallouts < ActiveRecord::Migration[8.1]
  def change
    create_table :guide_callouts do |t|
      t.references :guide_chapter, null: false, foreign_key: true
      t.string :kind, null: false, default: "important"
      t.string :title, null: false, default: ""
      t.text :body, null: false, default: ""
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :guide_callouts, [ :guide_chapter_id, :position ]
  end
end
