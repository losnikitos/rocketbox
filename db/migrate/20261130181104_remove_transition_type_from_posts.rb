# frozen_string_literal: true

# Transition choice is gone: uploaded video when attached, else cross-fade.
class RemoveTransitionTypeFromPosts < ActiveRecord::Migration[8.1]
  def change
    remove_column :posts, :transition_type, :string, null: false, default: "simple_fade"
  end
end
