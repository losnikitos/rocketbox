# frozen_string_literal: true

class CreateGuideSearchDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :guide_search_documents do |t|
      t.references :guide, null: false, foreign_key: true
      t.references :record, polymorphic: true, null: false, index: { unique: true, name: "index_guide_search_documents_on_record" }
      t.string :title, null: false, default: ""
      t.text :snippet, null: false, default: ""
      t.string :content_digest, null: false
      t.json :embedding, null: false
      t.string :embedding_model, null: false
      t.datetime :embedded_at, null: false

      t.timestamps
    end
  end
end
