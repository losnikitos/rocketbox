# frozen_string_literal: true

class AddUnderConstructionToGuideChapters < ActiveRecord::Migration[8.1]
  def change
    add_column :guide_chapters, :under_construction, :boolean, default: false, null: false
  end
end
