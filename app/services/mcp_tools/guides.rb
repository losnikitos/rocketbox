# frozen_string_literal: true

module McpTools
  module Guides
    module_function

    def serialize(guide)
      {
        id: guide.id,
        title: guide.title,
        slug: guide.slug,
        vertical: guide.vertical_slug,
        lede: guide.lede,
        published: guide.published,
        access: guide.access,
        cover_color: guide.cover_color,
        chapters_count: guide.chapters.size,
        rules_count: guide.rules.size,
        url: "#{McpAuth.base_url}/#{guide.vertical_slug}/guides/#{guide.slug}",
        studio_url: Base.studio_url("guides", guide.slug, vertical: guide.vertical_slug),
        markdown_url: "#{McpAuth.base_url}/#{guide.vertical_slug}/guides/#{guide.slug}.md"
      }
    end

    class List < Base
      tool_name "list_guides"
      description "List Studio guides for the session vertical (or override). Includes vertical on each row."

      input_schema(
        properties: {
          published: { type: "boolean", description: "When set, filter by published flag" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(published: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            scope = Guide.for_vertical(v.slug).includes(:chapters, :rules).order(:title)
            scope = scope.where(published:) unless published.nil?
            json(vertical: v.slug, guides: scope.map { Guides.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_guide"
      description "Get one guide by id or slug in the session vertical (or override), including chapter/rule outlines."

      input_schema(
        properties: {
          id: { type: "integer" },
          slug: { type: "string" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(id: nil, slug: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            guide = find_guide!(v, id:, slug:)
            json(
              Guides.serialize(guide).merge(
                chapters: guide.chapters.order(:position).map { |ch|
                  {
                    id: ch.id, title: ch.title, slug: ch.slug, position: ch.position, lede: ch.lede,
                    under_construction: ch.under_construction?,
                    rules: ch.rules.order(:position).map { |r| { id: r.id, number: r.number, title: r.title, position: r.position } }
                  }
                }
              )
            )
          end
        end

        def find_guide!(vertical, id:, slug:)
          scope = Guide.for_vertical(vertical.slug)
          return scope.friendly.find(slug) if slug.present?
          return scope.find(id) if id.present?

          raise ArgumentError, "id or slug required"
        end
      end
    end
  end
end
