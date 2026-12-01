# frozen_string_literal: true

ActiveAdmin.register GuideRule do
  menu label: "Guide Rules", priority: 34

  permit_params :guide_chapter_id, :number, :title, :body, :prompt, :position

  config.sort_order = "number_asc"

  filter :guide
  filter :chapter
  filter :number
  filter :title
  filter :created_at

  index do
    selectable_column
    id_column
    column(:guide) { |r| r.chapter.guide }
    column :chapter
    column :number
    column :title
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
      f.input :number
      f.input :title
      f.input :body, as: :text
      f.input :prompt, as: :text, hint: "Image prompt for Studio posts / agents"
      f.input :position, hint: "Shared with callouts in the chapter — lower comes first"
    end
    f.actions
  end
end
