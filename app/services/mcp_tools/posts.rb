# frozen_string_literal: true

module McpTools
  module Posts
    module_function

    def serialize(post)
      {
        id: post.id,
        vertical: post.vertical_slug,
        preset_slug: post.preset_slug,
        source: post.source,
        rules: post.rules_list,
        frames: post.frames.order(:position).map { |f|
          { id: f.id, position: f.position, rule_number: f.rule_number, file_url: Base.blob_url(f.file) }
        },
        studio_url: Base.studio_url("posts", post.id, vertical: post.vertical_slug),
        markdown_url: Base.studio_url("posts", post.id, vertical: post.vertical_slug, format: :md),
        created_at: post.created_at.iso8601,
        updated_at: post.updated_at.iso8601
      }
    end

    class List < Base
      tool_name "list_posts"
      description "List Studio posts for the session vertical."

      input_schema(
        properties: {
          preset_slug: { type: "string" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(preset_slug: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            Post.ensure_defaults!(v.slug)
            scope = Post.for_vertical(v.slug).includes(frames: { file_attachment: :blob }).order(created_at: :desc)
            scope = scope.where(preset_slug:) if preset_slug.present?
            json(vertical: v.slug, posts: scope.map { Posts.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_post"
      description "Get a Studio post with frames and scene list."

      input_schema(
        properties: {
          id: { type: "integer" },
          vertical: Base.vertical_property
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            post = Post.for_vertical(v.slug).includes(frames: { file_attachment: :blob }).find(id)
            json(Posts.serialize(post).merge(scenes: Scenes.serialize_list(post)))
          end
        end
      end
    end

    class Create < Base
      tool_name "create_post"
      description "Create a Studio post in the session vertical. Defaults to guide-promo preset."

      input_schema(
        properties: {
          preset_slug: { type: "string" },
          source: { type: "string", description: "Media bank item id as string" },
          rules: { type: "array", items: { type: "integer" }, description: "Ordered guide rule numbers" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(preset_slug: nil, source: "", rules: [], vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            slug = preset_slug.presence || Preset::GuidePromo::SLUG
            preset = Preset.find(slug)
            post = Post.create!(
              preset.default_post_attrs.merge(
                vertical_slug: v.slug,
                source: source.to_s,
                rules: Array(rules).map(&:to_i)
              )
            )
            json(Posts.serialize(post))
          end
        end
      end
    end

    class Update < Base
      tool_name "update_post"
      description "Update a Studio post source and/or ordered rules."

      input_schema(
        properties: {
          id: { type: "integer" },
          source: { type: "string" },
          rules: { type: "array", items: { type: "integer" } },
          preset_slug: { type: "string" },
          vertical: Base.vertical_property
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, source: nil, rules: nil, preset_slug: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            post = Post.for_vertical(v.slug).find(id)
            attrs = {}
            attrs[:source] = source.to_s unless source.nil?
            attrs[:rules] = Array(rules).map(&:to_i) unless rules.nil?
            attrs[:preset_slug] = preset_slug if preset_slug.present?
            post.update!(attrs)
            json(Posts.serialize(post.reload))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_post"
      description "Delete a Studio post."

      input_schema(
        properties: {
          id: { type: "integer" },
          vertical: Base.vertical_property
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            Post.for_vertical(v.slug).find(id).destroy!
            json(deleted: true, id:, vertical: v.slug)
          end
        end
      end
    end
  end
end
