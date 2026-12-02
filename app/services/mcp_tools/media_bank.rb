# frozen_string_literal: true

module McpTools
  module MediaBank
    module_function

    def serialize(media)
      {
        id: media.id,
        kind: media.kind,
        tags: media.tags.map { |t| { id: t.id, name: t.name } },
        file_url: Base.blob_url(media.file),
        content_type: media.file.attached? ? media.file.content_type : nil,
        studio_url: "#{McpAuth.base_url}/app/media_bank/#{media.id}",
        created_at: media.created_at.iso8601
      }
    end

    class List < Base
      tool_name "list_media_bank"
      description "List Studio media bank items. Optional tag name filter."

      input_schema(
        properties: {
          tag: { type: "string", description: "Tag name to require" },
          limit: { type: "integer", description: "Max items (default 50)" }
        }
      )

      class << self
        def call(tag: nil, limit: 50, server_context:)
          with_admin(server_context) do
            scope = LibraryMedia.bank.with_attached_file.includes(:tags).order(created_at: :desc)
            if tag.present?
              tag_record = Tag.find_by!(name: tag.to_s.delete_prefix("#").downcase)
              scope = scope.tagged_all([ tag_record.id ])
            end
            json(items: scope.limit(limit.to_i.clamp(1, 200)).map { MediaBank.serialize(it) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_media_bank_item"
      description "Get one media bank item by id."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            json(MediaBank.serialize(LibraryMedia.bank.with_attached_file.includes(:tags).find(id)))
          end
        end
      end
    end

    class Create < Base
      tool_name "create_media_bank_item"
      description "Upload a media bank photo from an https URL or data URI. Optional tag names."

      input_schema(
        properties: {
          image: { type: "string", description: "https URL or data URI" },
          tags: { type: "array", items: { type: "string" } }
        },
        required: [ "image" ]
      )

      class << self
        def call(image:, tags: [], server_context:)
          with_admin(server_context) do
            media = LibraryMedia.new(kind: "photo", folder: Folder.bank)
            attach_image!(media, :file, image)
            media.save!
            if tags.present?
              media.tags = Array(tags).map { |name| Tag.find_or_create_by!(name: name.to_s.delete_prefix("#").downcase.tr(" ", "-")) }
            end
            json(MediaBank.serialize(media.reload))
          end
        end
      end
    end

    class Update < Base
      tool_name "update_media_bank_item"
      description "Replace tags and/or the file on a media bank item. tags replaces the full set when provided."

      input_schema(
        properties: {
          id: { type: "integer" },
          image: { type: "string" },
          tags: { type: "array", items: { type: "string" } }
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, image: nil, tags: nil, server_context:)
          with_admin(server_context) do
            media = LibraryMedia.bank.find(id)
            attach_image!(media, :file, image) if image.present?
            media.save!
            unless tags.nil?
              media.tags = Array(tags).map { |name| Tag.find_or_create_by!(name: name.to_s.delete_prefix("#").downcase.tr(" ", "-")) }
            end
            json(MediaBank.serialize(media.reload))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_media_bank_item"
      description "Delete a media bank item."

      input_schema(properties: { id: { type: "integer" } }, required: [ "id" ])

      class << self
        def call(id:, server_context:)
          with_admin(server_context) do
            LibraryMedia.bank.find(id).destroy!
            json(deleted: true, id:)
          end
        end
      end
    end
  end
end
