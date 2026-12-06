# frozen_string_literal: true

module McpTools
  module GuideChapters
    module_function

    def serialize(chapter)
      {
        id: chapter.id,
        guide_id: chapter.guide_id,
        guide_slug: chapter.guide.slug,
        title: chapter.title,
        slug: chapter.slug,
        lede: chapter.lede,
        position: chapter.position,
        under_construction: chapter.under_construction?,
        vertical: chapter.guide.vertical_slug,
        studio_url: Base.studio_url("guides", chapter.guide.slug, chapter.slug, vertical: chapter.guide.vertical_slug)
      }
    end

    def find_guide!(guide_id:, guide_slug:, vertical: nil)
      scope = vertical ? Guide.for_vertical(vertical.slug) : Guide.all
      return scope.friendly.find(guide_slug) if guide_slug.present?
      return scope.find(guide_id) if guide_id.present?

      raise ArgumentError, "guide_id or guide_slug required"
    end

    class List < Base
      tool_name "list_guide_chapters"
      description "List chapters for a guide (by guide_id or guide_slug)."

      input_schema(
        properties: {
          guide_id: { type: "integer" },
          guide_slug: { type: "string" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(guide_id: nil, guide_slug: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            guide = GuideChapters.find_guide!(guide_id:, guide_slug:, vertical: v)
            json(vertical: v.slug, chapters: guide.chapters.order(:position).map { GuideChapters.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_guide_chapter"
      description "Get a guide chapter by id."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            chapter = GuideChapter.includes(:guide, :rules).find(id)
            json(GuideChapters.serialize(chapter).merge(
              rules: chapter.rules.order(:position).map { |r|
                { id: r.id, number: r.number, title: r.title, position: r.position }
              }
            ))
          end
        end
      end
    end

    class Create < Base
      tool_name "create_guide_chapter"
      description "Create a chapter on a guide in the session vertical (or override)."

      input_schema(
        properties: {
          guide_id: { type: "integer" },
          guide_slug: { type: "string" },
          title: { type: "string" },
          lede: { type: "string" },
          position: { type: "integer" },
          slug: { type: "string" },
          under_construction: { type: "boolean", description: "Mark chapter as WIP (yellow/black callout)" },
          vertical: Base.vertical_property
        },
        required: [ "title" ]
      )

      class << self
        def call(title:, guide_id: nil, guide_slug: nil, lede: "", position: nil, slug: nil, under_construction: false, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            guide = GuideChapters.find_guide!(guide_id:, guide_slug:, vertical: v)
            position ||= (guide.chapters.maximum(:position) || 0) + 1
            chapter = guide.chapters.create!(
              title:,
              lede: lede.to_s,
              position:,
              slug: slug.presence,
              under_construction: ActiveModel::Type::Boolean.new.cast(under_construction)
            )
            json(GuideChapters.serialize(chapter))
          end
        end
      end
    end

    class Update < Base
      tool_name "update_guide_chapter"
      description "Update a guide chapter's title, lede, position, slug, or under_construction flag."

      input_schema(
        properties: {
          id: { type: "integer" },
          title: { type: "string" },
          lede: { type: "string" },
          position: { type: "integer" },
          slug: { type: "string" },
          under_construction: { type: "boolean", description: "Mark chapter as WIP (yellow/black callout)" }
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, title: nil, lede: nil, position: nil, slug: nil, under_construction: nil, server_context:)
          with_admin(server_context) do
            chapter = GuideChapter.find(id)
            attrs = { title:, lede:, position:, slug: }.compact
            unless under_construction.nil?
              attrs[:under_construction] = ActiveModel::Type::Boolean.new.cast(under_construction)
            end
            chapter.update!(attrs)
            json(GuideChapters.serialize(chapter))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_guide_chapter"
      description "Delete a guide chapter and its rules."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            GuideChapter.find(id).destroy!
            json(deleted: true, id:)
          end
        end
      end
    end
  end
end
