# frozen_string_literal: true

ActiveAdmin.register GuideRule do
  menu label: "Guide Rules", priority: 34

  permit_params :guide_chapter_id, :number, :title, :body, :prompt, :position,
    :priority, :money_cost, :time_cost, :pdf, :remove_pdf

  controller do
    before_action only: :update do
      attrs = params[:guide_rule]
      attrs.delete(:pdf) if attrs && attrs[:pdf].blank?
    end
  end

  config.sort_order = "number_asc"

  filter :guide
  filter :chapter
  filter :number
  filter :title
  filter :priority
  filter :money_cost
  filter :time_cost
  filter :created_at

  index do
    selectable_column
    id_column
    column(:guide) { |r| r.chapter.guide }
    column :chapter
    column :number
    column :title
    column(:priority) { |r| "★" * r.priority.to_i if r.priority }
    column(:money_cost) { |r| "$" * r.money_cost.to_i if r.money_cost }
    column(:time_cost) { |r| "#{r.time_cost} clock#{"s" if r.time_cost != 1}" if r.time_cost }
    column :position
    column :updated_at
    actions
  end

  show do
    attributes_table do
      row :id
      row(:guide) { |r| r.chapter.guide }
      row :chapter
      row :number
      row :title
      row :body
      row :prompt
      row(:priority) { |r| "★" * r.priority.to_i if r.priority }
      row(:money_cost) { |r| "$" * r.money_cost.to_i if r.money_cost }
      row(:time_cost) { |r| "#{r.time_cost} clock#{"s" if r.time_cost != 1}" if r.time_cost }
      row :position
      row :pdf do |rule|
        if rule.pdf.attached?
          link_to rule.pdf.filename.to_s, rails_blob_path(rule.pdf, disposition: "attachment")
        end
      end
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :guide_chapter, collection: GuideChapter.includes(:guide).order(:guide_id, :position).map { |ch|
        [ "#{ch.guide.title} / #{ch.title}", ch.id ]
      }
      f.input :number
      f.input :title
      f.input :body, as: :text
      f.input :prompt, as: :text, hint: "Image prompt for Studio posts / agents"
      f.input :priority, as: :select, collection: { "★" => 1, "★★" => 2, "★★★" => 3 }, include_blank: "—",
        hint: "Optional 1–3 stars; blank hides on public/audit displays"
      f.input :money_cost, as: :select, collection: { "$" => 1, "$$" => 2, "$$$" => 3 }, include_blank: "—",
        hint: "Optional 1–3 $; blank hides"
      f.input :time_cost, as: :select, collection: { "1 clock" => 1, "2 clocks" => 2, "3 clocks" => 3 }, include_blank: "—",
        hint: "Optional 1–3 clocks; blank hides"
      f.input :position, hint: "Shared with callouts in the chapter — lower comes first"
      f.input :pdf, as: :file,
        hint: (f.object.pdf.attached? ? "Current: #{f.object.pdf.filename}. Uploading replaces it." : "Optional PDF checklist. Shown as a download under the rule.")
      if f.object.pdf.attached?
        f.input :remove_pdf, as: :boolean, label: "Remove the current PDF"
      end
    end
    f.actions
  end
end
