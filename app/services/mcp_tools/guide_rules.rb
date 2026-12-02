# frozen_string_literal: true

module McpTools
  module GuideRules
    module_function

    def serialize(rule)
      {
        id: rule.id,
        guide_id: rule.guide_id,
        guide_chapter_id: rule.guide_chapter_id,
        number: rule.number,
        title: rule.title,
        body: rule.body,
        prompt: rule.prompt,
        position: rule.position,
        examples_count: rule.examples.size
      }
    end

    class List < Base
      tool_name "list_guide_rules"
      description "List guide rules, optionally filtered by guide or chapter."

      input_schema(
        properties: {
          guide_id: { type: "integer" },
          guide_slug: { type: "string" },
          guide_chapter_id: { type: "integer" }
        }
      )

      class << self
        def call(guide_id: nil, guide_slug: nil, guide_chapter_id: nil, server_context:)
          with_admin(server_context) do
            scope = GuideRule.includes(:examples, :chapter, :guide).order(:number)
            if guide_chapter_id
              scope = scope.where(guide_chapter_id:)
            elsif guide_slug.present?
              scope = scope.joins(:guide).where(guides: { slug: guide_slug })
            elsif guide_id
              scope = scope.where(guide_id:)
            end
            json(rules: scope.map { GuideRules.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_guide_rule"
      description "Get a guide rule by id or by guide + number."

      input_schema(
        properties: {
          id: { type: "integer" },
          guide_slug: { type: "string" },
          number: { type: "integer" }
        }
      )

      class << self
        def call(id: nil, guide_slug: nil, number: nil, server_context:)
          with_admin(server_context) do
            rule = if id
              GuideRule.includes(:examples).find(id)
            elsif guide_slug.present? && number
              Guide.friendly.find(guide_slug).rules.includes(:examples).find_by!(number:)
            else
              raise ArgumentError, "id, or guide_slug + number, required"
            end
            json(GuideRules.serialize(rule).merge(
              examples: rule.examples.ordered.map { GuideRuleExamples.serialize(it) }
            ))
          end
        end
      end
    end

    class Create < Base
      tool_name "create_guide_rule"
      description "Create a guide rule in a chapter."

      input_schema(
        properties: {
          guide_chapter_id: { type: "integer" },
          number: { type: "integer" },
          title: { type: "string" },
          body: { type: "string" },
          prompt: { type: "string" },
          position: { type: "integer" }
        },
        required: [ "guide_chapter_id", "number", "title" ]
      )

      class << self
        def call(guide_chapter_id:, number:, title:, body: "", prompt: "", position: nil, server_context:)
          with_admin(server_context) do
            chapter = GuideChapter.find(guide_chapter_id)
            position ||= (chapter.rules.maximum(:position) || 0) + 1
            rule = chapter.rules.create!(number:, title:, body: body.to_s, prompt: prompt.to_s, position:)
            json(GuideRules.serialize(rule))
          end
        end
      end
    end

    class Update < Base
      tool_name "update_guide_rule"
      description "Update a guide rule."

      input_schema(
        properties: {
          id: { type: "integer" },
          number: { type: "integer" },
          title: { type: "string" },
          body: { type: "string" },
          prompt: { type: "string" },
          position: { type: "integer" },
          guide_chapter_id: { type: "integer" }
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, number: nil, title: nil, body: nil, prompt: nil, position: nil, guide_chapter_id: nil, server_context:)
          with_admin(server_context) do
            rule = GuideRule.find(id)
            rule.update!({ number:, title:, body:, prompt:, position:, guide_chapter_id: }.compact)
            json(GuideRules.serialize(rule))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_guide_rule"
      description "Delete a guide rule and its examples."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            GuideRule.find(id).destroy!
            json(deleted: true, id:)
          end
        end
      end
    end
  end
end
