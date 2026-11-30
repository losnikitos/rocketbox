# frozen_string_literal: true

class CreateGuideRuleExamples < ActiveRecord::Migration[8.1]
  def change
    create_table :guide_rule_examples do |t|
      t.references :guide_rule, null: false, foreign_key: { on_delete: :cascade }
      t.text :before_description, null: false, default: ""
      t.text :after_description, null: false, default: ""
      t.integer :position, null: false, default: 0

      t.timestamps
    end
  end
end
