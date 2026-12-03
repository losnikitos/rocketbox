# frozen_string_literal: true

ActiveAdmin.register BusinessAudit do
  actions :index, :show

  includes :user

  index do
    selectable_column
    id_column
    column :user
    column :vertical_slug
    column :status
    column :submitted_at
    column :inputs_ready_at
    column :paid_at
    column :created_at
    column "Inputs" do |audit|
      link_to "Open in app", audit_inputs_path(account: audit.user_id)
    end
    actions
  end

  filter :status, as: :select, collection: BusinessAudit::STATUSES
  filter :vertical_slug, as: :select, collection: BusinessAudit::VERTICAL_SLUGS
  filter :user
  filter :created_at
  filter :submitted_at
  filter :inputs_ready_at

  show do
    attributes_table do
      row :id
      row :user
      row(:inputs) { |audit| link_to "Open inputs in app", audit_inputs_path(account: audit.user_id) }
      row :vertical_slug
      row :status
      row :wishes
      row :notes
      row :submitted_at
      row :inputs_ready_at
      row :generating_started_at
      row :approved_at
      row :paid_at
      row :created_at
      row :updated_at
    end
  end
end
