# frozen_string_literal: true

ActiveAdmin.register BusinessAudit do
  permit_params :user_id, :vertical_slug, :status, :wishes, :notes,
                :submitted_at, :inputs_ready_at, :generating_started_at, :approved_at, :paid_at

  includes :user

  index do
    selectable_column
    id_column
    column :user
    column :vertical_slug
    column :status
    column :submitted_at
    column :paid_at
    column :created_at
    actions
  end

  filter :status, as: :select, collection: BusinessAudit::STATUSES
  filter :vertical_slug, as: :select, collection: BusinessAudit::VERTICAL_SLUGS
  filter :user
  filter :created_at

  form do |f|
    f.inputs do
      f.input :user
      f.input :vertical_slug, as: :select, collection: BusinessAudit::VERTICAL_SLUGS
      f.input :status, as: :select, collection: BusinessAudit::STATUSES
      f.input :wishes
      f.input :notes
      f.input :submitted_at, as: :datepicker
      f.input :inputs_ready_at, as: :datepicker
      f.input :generating_started_at, as: :datepicker
      f.input :approved_at, as: :datepicker
      f.input :paid_at, as: :datepicker
    end
    f.actions
  end
end
