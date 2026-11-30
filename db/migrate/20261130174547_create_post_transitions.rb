# frozen_string_literal: true

class CreatePostTransitions < ActiveRecord::Migration[8.1]
  def change
    create_table :post_transitions do |t|
      t.references :post, null: false, foreign_key: true
      t.integer :position, null: false

      t.timestamps
    end

    add_index :post_transitions, [ :post_id, :position ], unique: true
  end
end
