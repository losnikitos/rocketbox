# frozen_string_literal: true

class AddCoverColorToGuides < ActiveRecord::Migration[8.1]
  def up
    add_column :guides, :cover_color, :string, null: false, default: "teal"
    execute <<~SQL.squish
      UPDATE guides SET cover_color = 'indigo' WHERE slug = 'language-school'
    SQL
  end

  def down
    remove_column :guides, :cover_color
  end
end
