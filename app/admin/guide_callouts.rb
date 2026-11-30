# frozen_string_literal: true

ActiveAdmin.register GuideCallout do
  menu label: "Guide Callouts", priority: 35

  permit_params :guide_chapter_id, :kind, :title, :body, :position

  config.sort_order = "id_desc"

  filter :kind, as: :select, collection: GuideCallout::KINDS
  filter :guide_chapter
  filter :title
  filter :created_at

  index do
    selectable_column
    id_column
    column(:guide) { |c| c.chapter.guide }
    column :chapter
    column :kind
    column :title
    column :position
    column :updated_at
    actions
  end

  show do
    attributes_table do
      row :id
      row(:guide) { |c| c.chapter.guide }
      row :chapter
      row :kind
      row :title
      row :body
      row :position
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :guide_chapter, collection: GuideChapter.includes(:guide).order(:guide_id, :position).map { |ch|
        [ "#{ch.guide.title} / #{ch.title}", ch.id ]
      }
      f.input :kind, as: :select, collection: GuideCallout::KINDS
      f.input :title
      f.input :body, as: :text
      f.input :position, hint: "Shared with rules in the chapter — lower comes first"
    end
    f.actions
  end
end
