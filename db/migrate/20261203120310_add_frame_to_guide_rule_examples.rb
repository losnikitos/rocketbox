# frozen_string_literal: true

class AddFrameToGuideRuleExamples < ActiveRecord::Migration[8.1]
  def change
    add_column :guide_rule_examples, :frame, :string, null: false, default: "photo"
  end
end
