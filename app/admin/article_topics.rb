ActiveAdmin.register ArticleTopic do
  menu parent: "Studio", label: "Article topics", priority: 42
  permit_params :name, article_ids: []

  config.sort_order = "name_asc"
  config.filters = false

  index do
    selectable_column
    id_column
    column :name
    column("Articles") { it.articles.count }
    actions
  end

  show do
    attributes_table do
      row :id
      row :name
      row("Articles") { resource.articles.ordered.map(&:name).join(", ").presence || "—" }
    end
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :articles, as: :check_boxes, collection: Article.ordered
    end
    f.actions
  end
end
