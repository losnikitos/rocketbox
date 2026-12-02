# frozen_string_literal: true

module McpTools
  module Guides
    module_function

    def serialize(guide)
      {
        id: guide.id,
        title: guide.title,
        slug: guide.slug,
        lede: guide.lede,
        published: guide.published,
        access: guide.access,
        cover_color: guide.cover_color,
        chapters_count: guide.chapters.size,
        rules_count: guide.rules.size,
        url: "#{McpAuth.base_url}/guides/#{guide.slug}",
        studio_url: "#{McpAuth.base_url}/app/guides/#{guide.slug}",
        markdown_url: "#{McpAuth.base_url}/guides/#{guide.slug}.md"
      }
    end

    class List < Base
      tool_name "list_guides"
      description "List Studio guides (title, slug, published)."

      input_schema(
        properties: {
          published: { type: "boolean", description: "When set, filter by published flag" }
        }
      )

      class << self
        def call(published: nil, server_context:)
          with_admin(server_context) do
            scope = Guide.includes(:chapters, :rules).order(:title)
            scope = scope.where(published:) unless published.nil?
            json(guides: scope.map { Guides.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_guide"
      description "Get one guide by id or slug, including chapter/rule outlines."

      input_schema(
        properties: {
          id: { type: "integer" },
          slug: { type: "string" }
        }
      )

      class << self
        def call(id: nil, slug: nil, server_context:)
          with_admin(server_context) do
            guide = find_guide!(id:, slug:)
            json(
              Guides.serialize(guide).merge(
                chapters: guide.chapters.order(:position).map { |ch|
                  {
                    id: ch.id, title: ch.title, slug: ch.slug, position: ch.position, lede: ch.lede,
                    rules: ch.rules.order(:position).map { |r| { id: r.id, number: r.number, title: r.title, position: r.position } }
                  }
                }
              )
            )
          end
        end

        def find_guide!(id:, slug:)
          return Guide.friendly.find(slug) if slug.present?
          return Guide.find(id) if id.present?

          raise ArgumentError, "id or slug required"
        end
      end
    end
  end
end
