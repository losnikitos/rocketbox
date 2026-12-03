# frozen_string_literal: true

ActiveAdmin.register McpRubyRun do
  menu parent: "Admin", label: "MCP Ruby runs", priority: 90

  actions :index, :show

  includes :user

  filter :status, as: :select, collection: McpRubyRun::STATUSES
  filter :user
  filter :created_at

  index do
    id_column
    column :user
    column :status
    column(:code) { |run| truncate(run.code, length: 80) }
    column :duration_ms
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :user
      row :status
      row(:code) { |run| pre run.code }
      row :code_bytes
      row :error_class
      row :error_message
      row :stdout_bytes
      row :stderr_bytes
      row :result_bytes
      row :output_digest
      row :duration_ms
      row :created_at
    end
  end
end
