# frozen_string_literal: true

module McpTools
  module Scenes
    module_function

    def serialize(scene, post:)
      {
        post_id: post.id,
        slug: scene.slug,
        kind: scene.kind.to_s,
        label: scene.label,
        text: scene.text,
        href: scene.href,
        has_uploaded_video: scene.uploaded_video?,
        canvas_url: "#{Base.studio_url(post.vertical_slug, "posts", post.id)}/canvas?scene=#{CGI.escape(scene.slug)}"
      }
    end

    def serialize_list(post)
      post.scenes.map { serialize(it, post:) }
    end

    class List < Base
      tool_name "list_post_scenes"
      description "List computed Studio scenes for a post (preset scene formula)."

      input_schema(properties: { post_id: { type: "integer" } }, required: [ "post_id" ])

      class << self
        def call(post_id:, server_context:)
          with_admin(server_context) do
            post = Post.find(post_id)
            json(scenes: Scenes.serialize_list(post))
          end
        end
      end
    end

    class Get < Base
      tool_name "get_post_scene"
      description "Get one post scene by slug."

      input_schema(
        properties: {
          post_id: { type: "integer" },
          slug: { type: "string" }
        },
        required: [ "post_id", "slug" ]
      )

      class << self
        def call(post_id:, slug:, server_context:)
          with_admin(server_context) do
            post = Post.find(post_id)
            scene = post.find_scene(slug)
            json(Scenes.serialize(scene, post:))
          end
        end
      end
    end

    class AttachFrame < Base
      tool_name "attach_post_frame"
      description "Attach or replace a generated PostFrame image for a rule position (v1 = position 1)."

      input_schema(
        properties: {
          post_id: { type: "integer" },
          position: { type: "integer", description: "1-based frame index (v1, v2, …)" },
          rule_number: { type: "integer" },
          image: { type: "string", description: "https URL or data URI" }
        },
        required: [ "post_id", "position", "rule_number", "image" ]
      )

      class << self
        def call(post_id:, position:, rule_number:, image:, server_context:)
          with_admin(server_context) do
            post = Post.find(post_id)
            frame = post.frames.find_or_initialize_by(position: position.to_i)
            frame.rule_number = rule_number.to_i
            attach_image!(frame, :file, image)
            frame.save!
            post.invalidate_renders!
            json(
              id: frame.id,
              post_id: post.id,
              position: frame.position,
              rule_number: frame.rule_number,
              file_url: blob_url(frame.file)
            )
          end
        end
      end
    end

    class ListPresets < Base
      tool_name "list_presets"
      description "List coded Studio presets (scene formulas)."

      class << self
        def call(server_context:)
          with_admin(server_context) do
            json(presets: Preset.all.map { |p| { slug: p.slug, name: p.name } })
          end
        end
      end
    end
  end
end
