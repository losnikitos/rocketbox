# frozen_string_literal: true

class AddKindAndTemplateToGuideRuleExamples < ActiveRecord::Migration[8.1]
  def change
    add_column :guide_rule_examples, :kind, :string, null: false, default: "image"
    add_column :guide_rule_examples, :template, :string
  end
end
