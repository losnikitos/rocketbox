# frozen_string_literal: true

class AddPriorityAndCostDimensionsToGuideRules < ActiveRecord::Migration[8.1]
  def change
    add_column :guide_rules, :priority, :integer
    add_column :guide_rules, :money_cost, :integer
    add_column :guide_rules, :time_cost, :integer
  end
end
