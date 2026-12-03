# frozen_string_literal: true

class CreateMcpRubyRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :mcp_ruby_runs do |t|
      t.references :user, null: false, foreign_key: true
      t.text :code, null: false
      t.integer :code_bytes, null: false, default: 0
      t.string :status, null: false
      t.string :error_class
      t.text :error_message
      t.integer :stdout_bytes, null: false, default: 0
      t.integer :stderr_bytes, null: false, default: 0
      t.integer :result_bytes, null: false, default: 0
      t.string :output_digest
      t.integer :duration_ms, null: false, default: 0
      t.datetime :created_at, null: false
    end

    add_index :mcp_ruby_runs, :created_at
    add_index :mcp_ruby_runs, :status
  end
end
