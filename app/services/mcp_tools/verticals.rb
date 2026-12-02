# frozen_string_literal: true

module McpTools
  module Verticals
    module_function

    def serialize(vertical, current: false)
      vertical.as_json.merge(current: current)
    end

    class List < Base
      tool_name "list_verticals"
      description "List Studio verticals (barbershops, language-schools). Mostly static."

      input_schema(properties: {})

      class << self
        def call(server_context:)
          with_admin(server_context) do |user|
            current = user.studio_vertical_slug
            json(
              verticals: Vertical.all.map { Verticals.serialize(it, current: it.slug == current) },
              current_vertical: current
            )
          end
        end
      end
    end

    class Get < Base
      tool_name "get_vertical"
      description "Get the current MCP session vertical (from set_vertical), or one by slug."

      input_schema(
        properties: {
          slug: { type: "string", description: "Optional vertical slug; omit for the session vertical" }
        }
      )

      class << self
        def call(slug: nil, server_context:)
          with_admin(server_context) do |user|
            vertical = if slug.present?
              Vertical.find(slug)
            else
              resolve_vertical!(user, nil)
            end
            json(Verticals.serialize(vertical, current: vertical.slug == user.studio_vertical_slug))
          end
        end
      end
    end

    class Set < Base
      tool_name "set_vertical"
      description "Set the MCP session vertical for this admin. Other tools use it until you switch; pass vertical= to override per call."

      input_schema(
        properties: {
          slug: { type: "string", description: "barbershops or language-schools" }
        },
        required: [ "slug" ]
      )

      class << self
        def call(slug:, server_context:)
          with_admin(server_context) do |user|
            vertical = Vertical.find(slug)
            user.update!(studio_vertical_slug: vertical.slug)
            json(
              ok: true,
              vertical: Verticals.serialize(vertical, current: true),
              message: "Session vertical is now #{vertical.slug}. Tools scope to it unless you pass vertical=."
            )
          end
        end
      end
    end
  end
end
