# frozen_string_literal: true

module McpTools
  module MediaBank
    module_function

    def serialize(media, vertical:)
      {
        id: media.id,
        vertical: vertical.slug,
        kind: media.kind,
        tags: media.tags.map { |t| { id: t.id, name: t.name } },
        file_url: Base.blob_url(media.file),
        content_type: media.file.attached? ? media.file.content_type : nil,
        studio_url: Base.studio_url("media_bank", media.id, vertical: vertical.slug),
        created_at: media.created_at.iso8601
      }
    end

    class List < Base
      tool_name "list_media_bank"
      description "List Studio media bank items for the session vertical. Optional tag name filter."

      input_schema(
        properties: {
          tag: { type: "string", description: "Tag name to require" },
          limit: { type: "integer", description: "Max items (default 50)" },
          vertical: Base.vertical_property
        }
      )

      class << self
        def call(tag: nil, limit: 50, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            scope = LibraryMedia.bank_for(v).with_attached_file.includes(:tags).order(created_at: :desc)
            if tag.present?
              tag_record = Tag.find_by!(name: tag.to_s.delete_prefix("#").downcase)
              scope = scope.tagged_all([ tag_record.id ])
            end
            json(vertical: v.slug, items: scope.limit(limit.to_i.clamp(1, 200)).map { MediaBank.serialize(it, vertical: v) })
          end
        end
      end
    end

    class Get < Base
      tool_name "get_media_bank_item"
      description "Get one media bank item by id in the session vertical."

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
            json(MediaBank.serialize(LibraryMedia.bank_for(v).with_attached_file.includes(:tags).find(id), vertical: v))
          end
        end
      end
    end

    class Create < Base
      tool_name "create_media_bank_item"
      description "Upload a media bank photo into the session vertical from an https URL or data URI. Optional tag names."

      input_schema(
        properties: {
          image: { type: "string", description: "https URL or data URI" },
          tags: { type: "array", items: { type: "string" } },
          vertical: Base.vertical_property
        },
        required: [ "image" ]
      )

      class << self
        def call(image:, tags: [], vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            media = LibraryMedia.new(kind: "photo", folder: v.bank_folder)
            attach_image!(media, :file, image)
            media.save!
            if tags.present?
              media.tags = Array(tags).map { |name| Tag.find_or_create_by!(name: name.to_s.delete_prefix("#").downcase.tr(" ", "-")) }
            end
            json(MediaBank.serialize(media.reload, vertical: v))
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
          tags: { type: "array", items: { type: "string" } },
          vertical: Base.vertical_property
        },
        required: [ "id" ]
      )

      class << self
        def call(id:, image: nil, tags: nil, vertical: nil, server_context:)
          with_admin(server_context) do |user|
            v = resolve_vertical!(user, vertical)
            media = LibraryMedia.bank_for(v).find(id)
            attach_image!(media, :file, image) if image.present?
            media.save!
            unless tags.nil?
              media.tags = Array(tags).map { |name| Tag.find_or_create_by!(name: name.to_s.delete_prefix("#").downcase.tr(" ", "-")) }
            end
            json(MediaBank.serialize(media.reload, vertical: v))
          end
        end
      end
    end

    class Delete < Base
      tool_name "delete_media_bank_item"
      description "Delete a media bank item in the session vertical."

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
            LibraryMedia.bank_for(v).find(id).destroy!
            json(deleted: true, id:, vertical: v.slug)
          end
        end
      end
    end
  end
end
