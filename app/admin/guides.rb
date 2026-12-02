# frozen_string_literal: true

ActiveAdmin.register Guide do
  menu label: "Guides", priority: 33

  permit_params :title, :slug, :vertical_slug, :lede, :promo, :access, :published, :cover_color, :cover_image

  config.sort_order = "title_asc"

  filter :title
  filter :slug
  filter :vertical_slug
  filter :published
  filter :access
  filter :cover_color

  index do
    selectable_column
    id_column
    column :title
    column :slug
    column :vertical_slug
    column :cover_color
    column :access
    column :published
    column :updated_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :title
      row :slug
      row :vertical_slug
      row :lede
      row :promo
      row :cover_color
      row :cover_image
      row :access
      row :published
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :title
      f.input :slug
      f.input :vertical_slug, as: :select, collection: Vertical::SLUGS, include_blank: false
      f.input :lede, as: :text
      f.input :promo, as: :text
      f.input :cover_color, as: :select, collection: Guide.cover_colors.keys, include_blank: false
      f.input :cover_image
      f.input :access, as: :select, collection: Guide::ACCESS, include_blank: false
      f.input :published
    end
    f.actions
  end
end
