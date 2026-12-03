# frozen_string_literal: true

class AddProductIntentToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :product_intent, :string, null: false, default: "audit"
    add_index :users, :product_intent
  end
end
