# frozen_string_literal: true

ActiveAdmin.register PostSticker do
  menu label: "Post Stickers", priority: 40

  permit_params :preset_slug, :slug, :name, :position, :image

  config.sort_order = "preset_slug_asc"
  config.filters = true

  filter :preset_slug
  filter :slug
  filter :name

  controller do
    before_action only: :update do
      attrs = params[:post_sticker]
      attrs.delete(:image) if attrs && attrs[:image].blank?
    end
  end

  index do
    selectable_column
    id_column
    column :preset_slug
    column :slug
    column :name
    column :position
    column :image do |sticker|
      if sticker.image.attached?
        image_tag url_for(sticker.image), alt: sticker.name, style: "max-height: 80px; width: auto;"
      end
    end
    column :updated_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :preset_slug
      row :slug
      row :name
      row :position
      row :image do |sticker|
        if sticker.image.attached?
          div { image_tag url_for(sticker.image), style: "max-width: 320px; height: auto;" }
          div { link_to sticker.image.filename, rails_blob_path(sticker.image, disposition: "attachment") }
        end
      end
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :preset_slug, as: :select, collection: Preset.all.map { [ "#{it.name} (#{it.slug})", it.slug ] }
      f.input :slug, hint: "confused, idea, character, …"
      f.input :name
      f.input :position
      f.input :image, as: :file, hint: (f.object.image.attached? ? "Current: #{f.object.image.filename}" : "PNG with transparency")
    end
    f.actions
  end
end
