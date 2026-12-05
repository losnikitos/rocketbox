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
    column :generation_error
    column :submitted_at
    column :inputs_ready_at
    column :paid_at
    column :created_at
    column "Guide request" do |audit|
      link_to "Open", guide_request_path(audit, vertical: audit.vertical_slug)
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
      row(:guide_request) { |a| link_to "Open guide request", guide_request_path(a, vertical: a.vertical_slug) }
      row :vertical_slug
      row :status
      row :generation_error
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

    panel "Selected rules" do
      table_for resource.audit_rules.includes(:guide_rule, examples: :before_media) do
        column :position
        column("Rule") { |r| "##{r.guide_rule.number} #{r.guide_rule.title}" }
        column("Chapter") { |r| r.guide_rule.chapter.title }
        column :hidden
        column("Before") { |r| r.before_ready? ? "yes" : "missing" }
        column("After") do |r|
          example = r.examples.first
          if example&.after_ready?
            "yes"
          elsif example&.after_failed?
            "error: #{example.after_error}"
          else
            "pending"
          end
        end
      end
    end
  end
end
