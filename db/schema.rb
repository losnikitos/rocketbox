# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_07_153844) do
  create_table "active_admin_comments", force: :cascade do |t|
    t.string "namespace"
    t.text "body"
    t.string "resource_type"
    t.integer "resource_id"
    t.string "author_type"
    t.integer "author_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_active_admin_comments_on_author"
    t.index ["namespace"], name: "index_active_admin_comments_on_namespace"
    t.index ["resource_type", "resource_id"], name: "index_active_admin_comments_on_resource"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "article_topics", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_article_topics_on_name", unique: true
  end

  create_table "article_topics_articles", id: false, force: :cascade do |t|
    t.integer "article_id", null: false
    t.integer "article_topic_id", null: false
    t.index ["article_id", "article_topic_id"], name: "index_articles_article_topics_uniqueness", unique: true
    t.index ["article_topic_id"], name: "index_article_topics_articles_on_article_topic_id"
  end

  create_table "articles", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.text "summary", default: "", null: false
    t.text "body", default: "", null: false
    t.string "source_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "vertical_slug", default: "barbershops", null: false
    t.index ["slug"], name: "index_articles_on_slug"
    t.index ["vertical_slug", "slug"], name: "index_articles_on_vertical_slug_and_slug", unique: true
  end

  create_table "business_audit_examples", force: :cascade do |t|
    t.integer "business_audit_rule_id", null: false
    t.integer "before_media_id"
    t.integer "position", default: 0, null: false
    t.boolean "hidden", default: false, null: false
    t.text "after_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["before_media_id"], name: "index_business_audit_examples_on_before_media_id"
    t.index ["business_audit_rule_id", "position"], name: "idx_on_business_audit_rule_id_position_d872536530"
    t.index ["business_audit_rule_id"], name: "index_business_audit_examples_on_business_audit_rule_id"
  end

  create_table "business_audit_rules", force: :cascade do |t|
    t.integer "business_audit_id", null: false
    t.integer "guide_rule_id", null: false
    t.integer "position", default: 0, null: false
    t.boolean "hidden", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_audit_id", "guide_rule_id"], name: "index_business_audit_rules_on_audit_and_guide_rule", unique: true
    t.index ["business_audit_id", "position"], name: "index_business_audit_rules_on_business_audit_id_and_position"
    t.index ["business_audit_id"], name: "index_business_audit_rules_on_business_audit_id"
    t.index ["guide_rule_id"], name: "index_business_audit_rules_on_guide_rule_id"
  end

  create_table "business_audits", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "vertical_slug", default: "barbershops", null: false
    t.string "status", default: "intake", null: false
    t.text "wishes"
    t.text "notes"
    t.datetime "submitted_at"
    t.datetime "inputs_ready_at"
    t.datetime "generating_started_at"
    t.datetime "approved_at"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "generation_error"
    t.index ["status"], name: "index_business_audits_on_status"
    t.index ["user_id"], name: "index_business_audits_on_user_id"
    t.index ["user_id"], name: "index_business_audits_open_per_user", unique: true, where: "status != 'unlocked'"
    t.index ["vertical_slug"], name: "index_business_audits_on_vertical_slug"
  end

  create_table "chats", force: :cascade do |t|
    t.bigint "ruby_llm_model_id", null: false
    t.boolean "cancelled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["ruby_llm_model_id"], name: "index_chats_on_ruby_llm_model_id"
    t.index ["user_id"], name: "index_chats_on_user_id", unique: true
  end

  create_table "crawls", force: :cascade do |t|
    t.string "provider", null: false
    t.text "data_instruction", null: false
    t.string "status", default: "pending", null: false
    t.text "error"
    t.json "extracted"
    t.string "screenshot_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "link_id", null: false
    t.index ["link_id"], name: "index_crawls_on_link_id"
  end

  create_table "data_migrations", primary_key: "version", id: :string, force: :cascade do |t|
  end

  create_table "documents", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "title", null: false
    t.text "body", default: "", null: false
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_documents_on_slug", unique: true
  end

  create_table "folders", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "parent_id"
    t.string "color", default: "sky", null: false
    t.string "kind", default: "media", null: false
    t.index ["parent_id", "slug"], name: "index_folders_on_parent_id_and_slug", unique: true
    t.index ["parent_id"], name: "index_folders_on_parent_id"
  end

  create_table "friendly_id_slugs", force: :cascade do |t|
    t.string "slug", null: false
    t.integer "sluggable_id", null: false
    t.string "sluggable_type"
    t.string "scope"
    t.datetime "created_at"
    t.index ["slug", "sluggable_type", "scope"], name: "index_friendly_id_slugs_on_slug_and_sluggable_type_and_scope", unique: true
    t.index ["sluggable_type", "sluggable_id"], name: "index_friendly_id_slugs_on_sluggable_type_and_sluggable_id"
  end

  create_table "guide_callouts", force: :cascade do |t|
    t.integer "guide_chapter_id", null: false
    t.string "kind", default: "important", null: false
    t.string "title", default: "", null: false
    t.text "body", default: "", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["guide_chapter_id", "position"], name: "index_guide_callouts_on_guide_chapter_id_and_position"
    t.index ["guide_chapter_id"], name: "index_guide_callouts_on_guide_chapter_id"
  end

  create_table "guide_chapters", force: :cascade do |t|
    t.integer "guide_id", null: false
    t.string "title", null: false
    t.string "slug", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "lede", default: "", null: false
    t.boolean "under_construction", default: false, null: false
    t.index ["guide_id", "slug"], name: "index_guide_chapters_on_guide_id_and_slug", unique: true
    t.index ["guide_id"], name: "index_guide_chapters_on_guide_id"
  end

  create_table "guide_rule_examples", force: :cascade do |t|
    t.integer "guide_rule_id", null: false
    t.text "before_description", default: "", null: false
    t.text "after_description", default: "", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "frame", default: "photo", null: false
    t.string "kind", default: "image", null: false
    t.string "template"
    t.index ["guide_rule_id"], name: "index_guide_rule_examples_on_guide_rule_id"
  end

  create_table "guide_rules", force: :cascade do |t|
    t.integer "guide_id", null: false
    t.integer "guide_chapter_id", null: false
    t.integer "number", null: false
    t.string "title", null: false
    t.text "body", default: "", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "prompt", default: "", null: false
    t.integer "priority"
    t.integer "money_cost"
    t.integer "time_cost"
    t.string "slug", null: false
    t.index ["guide_chapter_id"], name: "index_guide_rules_on_guide_chapter_id"
    t.index ["guide_id", "number"], name: "index_guide_rules_on_guide_id_and_number", unique: true
    t.index ["guide_id", "slug"], name: "index_guide_rules_on_guide_id_and_slug", unique: true
    t.index ["guide_id"], name: "index_guide_rules_on_guide_id"
  end

  create_table "guide_search_documents", force: :cascade do |t|
    t.integer "guide_id", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.string "title", default: "", null: false
    t.text "snippet", default: "", null: false
    t.string "content_digest", null: false
    t.json "embedding", null: false
    t.string "embedding_model", null: false
    t.datetime "embedded_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["guide_id"], name: "index_guide_search_documents_on_guide_id"
    t.index ["record_type", "record_id"], name: "index_guide_search_documents_on_record", unique: true
  end

  create_table "guides", force: :cascade do |t|
    t.string "title", null: false
    t.string "slug", null: false
    t.text "lede", default: "", null: false
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "cover_image"
    t.text "promo", default: "", null: false
    t.string "access", default: "free", null: false
    t.string "cover_color", default: "teal", null: false
    t.string "vertical_slug", default: "barbershops", null: false
    t.index ["slug"], name: "index_guides_on_slug", unique: true
    t.index ["vertical_slug"], name: "index_guides_on_vertical_slug"
  end

  create_table "incoming_messages", force: :cascade do |t|
    t.string "channel", null: false
    t.string "external_id"
    t.string "sender"
    t.string "chat_id"
    t.string "kind"
    t.text "body"
    t.json "payload", null: false
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel", "external_id"], name: "index_incoming_messages_on_channel_and_external_id"
    t.index ["created_at"], name: "index_incoming_messages_on_created_at"
    t.index ["user_id"], name: "index_incoming_messages_on_user_id"
  end

  create_table "jobs", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "posts_count", default: 0, null: false
    t.index ["user_id", "slug"], name: "index_jobs_on_user_id_and_slug", unique: true
  end

  create_table "library_media", force: :cascade do |t|
    t.string "telegram_file_id"
    t.string "telegram_file_unique_id"
    t.integer "chat_id"
    t.integer "from_id"
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "whatsapp_media_id"
    t.string "whatsapp_from"
    t.string "source_url"
    t.integer "folder_id", null: false
    t.integer "job_id"
    t.index ["folder_id"], name: "index_library_media_on_folder_id"
    t.index ["job_id"], name: "index_library_media_on_job_id"
    t.index ["telegram_file_unique_id"], name: "index_library_media_on_telegram_file_unique_id", unique: true
    t.index ["user_id", "source_url"], name: "index_library_media_on_user_id_and_source_url"
    t.index ["user_id"], name: "index_library_media_on_user_id"
    t.index ["whatsapp_media_id"], name: "index_library_media_on_whatsapp_media_id", unique: true
  end

  create_table "library_media_tags", id: false, force: :cascade do |t|
    t.integer "library_media_id", null: false
    t.integer "tag_id", null: false
    t.index ["library_media_id", "tag_id"], name: "index_library_media_tags_on_library_media_id_and_tag_id", unique: true
    t.index ["tag_id"], name: "index_library_media_tags_on_tag_id"
  end

  create_table "links", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "url", null: false
    t.string "source", default: "app", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "url"], name: "index_links_on_user_id_and_url", unique: true
    t.index ["user_id"], name: "index_links_on_user_id"
  end

  create_table "mcp_access_tokens", force: :cascade do |t|
    t.integer "mcp_oauth_application_id", null: false
    t.integer "user_id", null: false
    t.string "token_digest", null: false
    t.string "refresh_token_digest"
    t.string "scopes", default: "", null: false
    t.string "resource", null: false
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["mcp_oauth_application_id"], name: "index_mcp_access_tokens_on_mcp_oauth_application_id"
    t.index ["refresh_token_digest"], name: "index_mcp_access_tokens_on_refresh_token_digest", unique: true
    t.index ["token_digest"], name: "index_mcp_access_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_mcp_access_tokens_on_user_id"
  end

  create_table "mcp_authorization_codes", force: :cascade do |t|
    t.integer "mcp_oauth_application_id", null: false
    t.integer "user_id", null: false
    t.string "code_digest", null: false
    t.string "redirect_uri", null: false
    t.string "code_challenge", null: false
    t.string "code_challenge_method", default: "S256", null: false
    t.string "scopes", default: "", null: false
    t.string "resource", null: false
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code_digest"], name: "index_mcp_authorization_codes_on_code_digest", unique: true
    t.index ["mcp_oauth_application_id"], name: "index_mcp_authorization_codes_on_mcp_oauth_application_id"
    t.index ["user_id"], name: "index_mcp_authorization_codes_on_user_id"
  end

  create_table "mcp_oauth_applications", force: :cascade do |t|
    t.string "client_id", null: false
    t.string "client_secret_digest"
    t.string "name", default: "", null: false
    t.json "redirect_uris", default: [], null: false
    t.boolean "confidential", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id"], name: "index_mcp_oauth_applications_on_client_id", unique: true
  end

  create_table "mcp_ruby_runs", force: :cascade do |t|
    t.integer "user_id", null: false
    t.text "code", null: false
    t.integer "code_bytes", default: 0, null: false
    t.string "status", null: false
    t.string "error_class"
    t.text "error_message"
    t.integer "stdout_bytes", default: 0, null: false
    t.integer "stderr_bytes", default: 0, null: false
    t.integer "result_bytes", default: 0, null: false
    t.string "output_digest"
    t.integer "duration_ms", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["created_at"], name: "index_mcp_ruby_runs_on_created_at"
    t.index ["status"], name: "index_mcp_ruby_runs_on_status"
    t.index ["user_id"], name: "index_mcp_ruby_runs_on_user_id"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "chat_id", null: false
    t.string "role", null: false
    t.text "content"
    t.boolean "cache_until_here", default: false, null: false
    t.text "thinking_text"
    t.text "thinking_signature"
    t.json "citations"
    t.json "server_tool_calls"
    t.json "raw_content"
    t.json "raw_reasoning"
    t.string "finish_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "cache_ttl"
    t.index ["chat_id"], name: "index_messages_on_chat_id"
  end

  create_table "outgoing_messages", force: :cascade do |t|
    t.string "channel", null: false
    t.string "external_id"
    t.string "recipient"
    t.string "kind"
    t.text "body"
    t.json "payload", null: false
    t.text "error"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["channel", "external_id"], name: "index_outgoing_messages_on_channel_and_external_id"
    t.index ["created_at"], name: "index_outgoing_messages_on_created_at"
    t.index ["user_id"], name: "index_outgoing_messages_on_user_id"
  end

  create_table "post_frames", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "position", null: false
    t.integer "rule_number", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id", "position"], name: "index_post_frames_on_post_id_and_position", unique: true
    t.index ["post_id"], name: "index_post_frames_on_post_id"
  end

  create_table "post_renders", force: :cascade do |t|
    t.integer "post_id", null: false
    t.string "status", default: "pending", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_post_renders_on_post_id"
  end

  create_table "post_stickers", force: :cascade do |t|
    t.string "preset_slug", null: false
    t.string "slug", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["preset_slug", "position"], name: "index_post_stickers_on_preset_slug_and_position"
    t.index ["preset_slug", "slug"], name: "index_post_stickers_on_preset_slug_and_slug", unique: true
  end

  create_table "post_transitions", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id", "position"], name: "index_post_transitions_on_post_id_and_position", unique: true
    t.index ["post_id"], name: "index_post_transitions_on_post_id"
  end

  create_table "posts", force: :cascade do |t|
    t.string "preset_slug", null: false
    t.string "source", default: "", null: false
    t.json "rules", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "vertical_slug", default: "barbershops", null: false
    t.index ["preset_slug"], name: "index_posts_on_preset_slug"
    t.index ["vertical_slug"], name: "index_posts_on_vertical_slug"
  end

  create_table "prompts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "folder_id", null: false
    t.integer "user_id"
    t.index ["folder_id"], name: "index_prompts_on_folder_id"
    t.index ["user_id"], name: "index_prompts_on_user_id"
  end

  create_table "reviews", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "customer_name", null: false
    t.integer "rating", null: false
    t.text "body"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", null: false
    t.integer "folder_id", null: false
    t.index ["folder_id"], name: "index_reviews_on_folder_id"
    t.index ["user_id"], name: "index_reviews_on_user_id"
  end

  create_table "rubric_posts", force: :cascade do |t|
    t.integer "rubric_id", null: false
    t.integer "library_media_id"
    t.datetime "published_at"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "scheduled_at", null: false
    t.index ["library_media_id", "scheduled_at"], name: "index_rubric_posts_on_library_media_id_and_scheduled_at"
    t.index ["rubric_id", "scheduled_at"], name: "index_rubric_posts_on_rubric_id_and_scheduled_at"
  end

  create_table "rubrics", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "folder_id", null: false
    t.string "name", null: false
    t.string "schedule", null: false
    t.string "format", default: "story", null: false
    t.string "color", default: "sky", null: false
    t.boolean "auto_publish", default: false, null: false
    t.datetime "next_run_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "tag_ids", default: [], null: false
    t.index ["folder_id"], name: "index_rubrics_on_folder_id"
    t.index ["next_run_at"], name: "index_rubrics_on_next_run_at"
    t.index ["user_id"], name: "index_rubrics_on_user_id"
  end

  create_table "ruby_llm_batches", force: :cascade do |t|
    t.string "provider_batch_id", null: false
    t.string "provider", null: false
    t.string "status", null: false
    t.string "raw_status"
    t.boolean "completed", default: false, null: false
    t.string "chat_type"
    t.string "batch_protocol"
    t.json "chat_ids", default: []
    t.json "request_counts"
    t.json "reported_cost"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "provider_batch_id"], name: "index_ruby_llm_batches_on_provider_and_provider_batch_id", unique: true
    t.index ["status"], name: "index_ruby_llm_batches_on_status"
  end

  create_table "ruby_llm_mcp_credentials", force: :cascade do |t|
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "key", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_ruby_llm_mcp_credentials_on_key", unique: true
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_mcp_credentials_on_owner"
  end

  create_table "ruby_llm_models", force: :cascade do |t|
    t.string "model_id", null: false
    t.string "name", null: false
    t.string "provider", null: false
    t.string "family"
    t.datetime "model_created_at"
    t.integer "context_window"
    t.integer "max_output_tokens"
    t.date "knowledge_cutoff"
    t.datetime "unlisted_at"
    t.json "modalities", default: {}
    t.json "capabilities", default: []
    t.json "pricing", default: {}
    t.json "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "enabled", default: false, null: false
    t.integer "position"
    t.integer "price_band"
    t.index ["family"], name: "index_ruby_llm_models_on_family"
    t.index ["provider", "model_id"], name: "index_ruby_llm_models_on_provider_and_model_id", unique: true
    t.index ["provider"], name: "index_ruby_llm_models_on_provider"
  end

  create_table "ruby_llm_provider_files", force: :cascade do |t|
    t.string "blob_key", null: false
    t.string "provider", null: false
    t.string "account", null: false
    t.text "file_id", null: false
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blob_key", "provider", "account"], name: "index_ruby_llm_provider_files_uniqueness", unique: true
  end

  create_table "ruby_llm_tool_calls", force: :cascade do |t|
    t.string "message_type", null: false
    t.bigint "message_id", null: false
    t.string "result_type"
    t.bigint "result_id"
    t.string "tool_call_id", null: false
    t.string "name", null: false
    t.text "thought_signature"
    t.string "approval"
    t.boolean "remote", default: false, null: false
    t.json "arguments", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "mcp_state"
    t.json "mcp_result"
    t.index ["message_type", "message_id"], name: "index_ruby_llm_tool_calls_on_message_type_and_message_id"
    t.index ["name"], name: "index_ruby_llm_tool_calls_on_name"
    t.index ["result_type", "result_id"], name: "index_ruby_llm_tool_calls_on_result_type_and_result_id"
    t.index ["tool_call_id"], name: "index_ruby_llm_tool_calls_on_tool_call_id", unique: true
  end

  create_table "ruby_llm_usages", force: :cascade do |t|
    t.string "chat_type"
    t.bigint "chat_id"
    t.string "message_type"
    t.bigint "message_id"
    t.string "operation", null: false
    t.string "provider", null: false
    t.string "model", null: false
    t.string "status", null: false
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.integer "cache_read_tokens"
    t.integer "cache_write_tokens"
    t.integer "thinking_tokens"
    t.decimal "input_cost", precision: 16, scale: 10
    t.decimal "output_cost", precision: 16, scale: 10
    t.decimal "cache_read_cost", precision: 16, scale: 10
    t.decimal "cache_write_cost", precision: 16, scale: 10
    t.decimal "thinking_cost", precision: 16, scale: 10
    t.decimal "total_cost", precision: 16, scale: 10
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "server_tool_use"
    t.string "owner_type"
    t.bigint "owner_id"
    t.index ["chat_type", "chat_id"], name: "index_ruby_llm_usages_on_chat_type_and_chat_id"
    t.index ["message_type", "message_id"], name: "index_ruby_llm_usages_on_message_type_and_message_id"
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_usages_on_owner"
    t.index ["status"], name: "index_ruby_llm_usages_on_status"
    t.check_constraint "operation IN ('chat', 'embedding', 'moderation', 'image', 'speech', 'transcription', 'ocr', 'rerank', 'judgment', 'video', 'research')"
    t.check_constraint "status IN ('pending', 'succeeded', 'failed', 'cancelled')"
  end

  create_table "services", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "price"
    t.string "duration"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_services_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "subscriptions", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "current_period_end"
    t.string "status"
    t.string "stripe_customer_id"
    t.string "stripe_subscription_id"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["stripe_customer_id"], name: "index_subscriptions_on_stripe_customer_id"
    t.index ["stripe_subscription_id"], name: "index_subscriptions_on_stripe_subscription_id", unique: true
    t.index ["user_id"], name: "index_subscriptions_on_user_id", unique: true
  end

  create_table "suggestions", force: :cascade do |t|
    t.integer "crawl_id", null: false
    t.string "key", null: false
    t.text "value", null: false
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crawl_id"], name: "index_suggestions_on_crawl_id"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_tags_on_name", unique: true
  end

  create_table "transformation_run_inputs", force: :cascade do |t|
    t.integer "transformation_run_id", null: false
    t.integer "position", default: 0, null: false
    t.string "item_type", null: false
    t.integer "item_id", null: false
    t.string "input", default: "", null: false
    t.index ["item_type", "item_id"], name: "index_transformation_run_inputs_on_item"
    t.index ["transformation_run_id", "position"], name: "idx_on_transformation_run_id_position_5552ff8e6c", unique: true
    t.index ["transformation_run_id"], name: "index_transformation_run_inputs_on_transformation_run_id"
  end

  create_table "transformation_runs", force: :cascade do |t|
    t.json "options", default: {}, null: false
    t.text "prompt_text"
    t.decimal "cost", precision: 10, scale: 6
    t.string "status", default: "running", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "transformation_id"
    t.integer "workflow_run_id"
    t.integer "workflow_node_id"
    t.string "result_type", null: false
    t.integer "result_id", null: false
    t.index ["result_type", "result_id"], name: "index_transformation_runs_on_result"
    t.index ["transformation_id"], name: "index_transformation_runs_on_transformation_id"
    t.index ["workflow_node_id"], name: "index_transformation_runs_on_workflow_node_id"
    t.index ["workflow_run_id"], name: "index_transformation_runs_on_workflow_run_id"
  end

  create_table "transformations", force: :cascade do |t|
    t.string "kind", default: "generate_image", null: false
    t.text "body", null: false
    t.json "options", default: {}, null: false
    t.json "layer_steps", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email"
    t.datetime "updated_at", null: false
    t.boolean "verified", default: false, null: false
    t.string "role", default: "user", null: false
    t.string "instagram_user_id"
    t.text "instagram_access_token"
    t.bigint "telegram_user_id"
    t.string "whatsapp_phone"
    t.string "name"
    t.string "business_name"
    t.text "business_hours"
    t.string "homepage_url"
    t.string "address"
    t.json "instagram_profile"
    t.string "phone"
    t.text "business_description"
    t.string "whatsapp_pending_question"
    t.datetime "whatsapp_login_at"
    t.string "brand_voice"
    t.string "password_digest"
    t.string "whatsapp_link_code"
    t.json "fresha_calendar"
    t.string "studio_vertical_slug"
    t.string "product_intent", default: "audit", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["product_intent"], name: "index_users_on_product_intent"
    t.index ["studio_vertical_slug"], name: "index_users_on_studio_vertical_slug"
    t.index ["whatsapp_link_code"], name: "index_users_on_whatsapp_link_code", unique: true
    t.index ["whatsapp_phone"], name: "index_users_on_whatsapp_phone"
  end

  create_table "workflow_edges", force: :cascade do |t|
    t.integer "workflow_id", null: false
    t.integer "from_id", null: false
    t.integer "to_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "input", default: "", null: false
    t.index ["from_id", "to_id"], name: "index_workflow_edges_on_from_id_and_to_id", unique: true
    t.index ["from_id"], name: "index_workflow_edges_on_from_id"
    t.index ["to_id"], name: "index_workflow_edges_on_to_id"
    t.index ["workflow_id"], name: "index_workflow_edges_on_workflow_id"
  end

  create_table "workflow_nodes", force: :cascade do |t|
    t.integer "workflow_id", null: false
    t.integer "folder_id"
    t.integer "transformation_id"
    t.integer "x", default: 0, null: false
    t.integer "y", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "library_media_id"
    t.integer "take", default: 1, null: false
    t.json "tag_ids", default: [], null: false
    t.text "note"
    t.string "color", default: "amber", null: false
    t.json "pinned_ids", default: [], null: false
    t.string "media_type"
    t.boolean "include_subfolders", default: true, null: false
    t.index ["folder_id"], name: "index_workflow_nodes_on_folder_id"
    t.index ["library_media_id"], name: "index_workflow_nodes_on_library_media_id"
    t.index ["transformation_id"], name: "index_workflow_nodes_on_transformation_id"
    t.index ["workflow_id"], name: "index_workflow_nodes_on_workflow_id"
  end

  create_table "workflow_runs", force: :cascade do |t|
    t.integer "workflow_id", null: false
    t.string "name", default: "Draft", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "picks", default: {}, null: false
    t.string "status", default: "draft", null: false
    t.index ["workflow_id"], name: "index_workflow_runs_on_workflow_id"
  end

  create_table "workflows", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "autorun", default: false, null: false
    t.string "slug", null: false
    t.index ["slug"], name: "index_workflows_on_slug", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "article_topics_articles", "article_topics", on_delete: :cascade
  add_foreign_key "article_topics_articles", "articles", on_delete: :cascade
  add_foreign_key "business_audit_examples", "business_audit_rules"
  add_foreign_key "business_audit_examples", "library_media", column: "before_media_id"
  add_foreign_key "business_audit_rules", "business_audits"
  add_foreign_key "business_audit_rules", "guide_rules"
  add_foreign_key "business_audits", "users"
  add_foreign_key "chats", "ruby_llm_models"
  add_foreign_key "chats", "users"
  add_foreign_key "crawls", "links"
  add_foreign_key "folders", "folders", column: "parent_id"
  add_foreign_key "guide_callouts", "guide_chapters"
  add_foreign_key "guide_chapters", "guides"
  add_foreign_key "guide_rule_examples", "guide_rules", on_delete: :cascade
  add_foreign_key "guide_rules", "guide_chapters"
  add_foreign_key "guide_rules", "guides"
  add_foreign_key "guide_search_documents", "guides"
  add_foreign_key "incoming_messages", "users"
  add_foreign_key "jobs", "users"
  add_foreign_key "library_media", "folders"
  add_foreign_key "library_media", "jobs"
  add_foreign_key "library_media", "users"
  add_foreign_key "library_media_tags", "library_media", on_delete: :cascade
  add_foreign_key "library_media_tags", "tags", on_delete: :cascade
  add_foreign_key "links", "users"
  add_foreign_key "mcp_access_tokens", "mcp_oauth_applications"
  add_foreign_key "mcp_access_tokens", "users"
  add_foreign_key "mcp_authorization_codes", "mcp_oauth_applications"
  add_foreign_key "mcp_authorization_codes", "users"
  add_foreign_key "mcp_ruby_runs", "users"
  add_foreign_key "messages", "chats"
  add_foreign_key "outgoing_messages", "users"
  add_foreign_key "post_frames", "posts"
  add_foreign_key "post_renders", "posts"
  add_foreign_key "post_transitions", "posts"
  add_foreign_key "prompts", "folders"
  add_foreign_key "prompts", "users"
  add_foreign_key "reviews", "folders"
  add_foreign_key "reviews", "users"
  add_foreign_key "rubric_posts", "library_media", on_delete: :nullify
  add_foreign_key "rubric_posts", "rubrics", on_delete: :cascade
  add_foreign_key "rubrics", "folders"
  add_foreign_key "rubrics", "users"
  add_foreign_key "services", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "subscriptions", "users"
  add_foreign_key "suggestions", "crawls"
  add_foreign_key "transformation_run_inputs", "transformation_runs", on_delete: :cascade
  add_foreign_key "transformation_runs", "transformations", on_delete: :nullify
  add_foreign_key "transformation_runs", "workflow_nodes", on_delete: :nullify
  add_foreign_key "transformation_runs", "workflow_runs", on_delete: :cascade
  add_foreign_key "workflow_edges", "workflow_nodes", column: "from_id", on_delete: :cascade
  add_foreign_key "workflow_edges", "workflow_nodes", column: "to_id", on_delete: :cascade
  add_foreign_key "workflow_edges", "workflows", on_delete: :cascade
  add_foreign_key "workflow_nodes", "folders"
  add_foreign_key "workflow_nodes", "library_media", on_delete: :cascade
  add_foreign_key "workflow_nodes", "transformations"
  add_foreign_key "workflow_nodes", "workflows", on_delete: :cascade
  add_foreign_key "workflow_runs", "workflows", on_delete: :cascade
end
