# frozen_string_literal: true

module McpTools
  module GuideRuleExamples
    module_function

    def serialize(example)
      {
        id: example.id,
        guide_rule_id: example.guide_rule_id,
        position: example.position,
        frame: example.frame,
        before_description: example.before_description,
        after_description: example.after_description,
        before_image_url: Base.blob_url(example.before_image),
        after_image_url: Base.blob_url(example.after_image)
      }
    end

    class List < Base
      tool_name "list_guide_rule_examples"
      description "List before/after examples for a guide rule."

      input_schema(properties: { guide_rule_id: { type: "integer" } }, required: [ "guide_rule_id" ])

      class << self
        def call(guide_rule_id:, server_context:)
          with_admin(server_context) do
            rule = GuideRule.find(guide_rule_id)
            json(examples: rule.examples.ordered.map { GuideRuleExamples.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_guide_rule_example"
      description "Get one guide rule example."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) { json(GuideRuleExamples.serialize(GuideRuleExample.find(id))) }
        end
      end
    end

    class Create < Base
      tool_name "create_guide_rule_example"
      description "Create a before/after example. Pass image sources as https URLs or data: URIs."

      input_schema(
        properties: {
          guide_rule_id: { type: "integer" },
          before_description: { type: "string" },
          after_description: { type: "string" },
          before_image: { type: "string", description: "https URL or data URI" },
          after_image: { type: "string", description: "https URL or data URI" },
          position: { type: "integer" },
          frame: { type: "string", description: "photo (default) or phone" }
        },
        required: [ "guide_rule_id", "before_image", "after_image" ]
      )

      class << self
        def call(guide_rule_id:, before_image:, after_image:, before_description: "", after_description: "", position: nil, frame: nil, server_context:)
          with_admin(server_context) do
            rule = GuideRule.find(guide_rule_id)
            example = rule.examples.new(
              before_description: before_description.to_s,
              after_description: after_description.to_s,
              position:,
              frame: frame.presence || "photo"
            )
            attach_image!(example, :before_image, before_image)
            attach_image!(example, :after_image, after_image)
            example.save!
            json(GuideRuleExamples.serialize(example))
          end
        end
      end
    end

    class Update < Base
      tool_name "update_guide_rule_example"
      description "Update example captions, frame, and/or replace before/after images."

      input_schema(
        properties: {
          id: { type: "integer" },
          before_description: { type: "string" },
          after_description: { type: "string" },
          before_image: { type: "string" },
          after_image: { type: "string" },
          position: { type: "integer" },
          frame: { type: "string", description: "photo or phone" }
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, before_description: nil, after_description: nil, before_image: nil, after_image: nil, position: nil, frame: nil, server_context:)
          with_admin(server_context) do
            example = GuideRuleExample.find(id)
            example.assign_attributes({ before_description:, after_description:, position:, frame: }.compact)
            attach_image!(example, :before_image, before_image)
            attach_image!(example, :after_image, after_image)
            example.save!
            json(GuideRuleExamples.serialize(example))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_guide_rule_example"
      description "Delete a guide rule example."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            GuideRuleExample.find(id).destroy!
            json(deleted: true, id:)
          end
        end
      end
    end
  end
end
