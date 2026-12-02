# frozen_string_literal: true

class CreateMcpOauthTables < ActiveRecord::Migration[8.1]
  def change
    create_table :mcp_oauth_applications do |t|
      t.string :client_id, null: false
      t.string :client_secret_digest
      t.string :name, null: false, default: ""
      t.json :redirect_uris, null: false, default: []
      t.boolean :confidential, null: false, default: false
      t.timestamps
    end
    add_index :mcp_oauth_applications, :client_id, unique: true

    create_table :mcp_authorization_codes do |t|
      t.references :mcp_oauth_application, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :code_digest, null: false
      t.string :redirect_uri, null: false
      t.string :code_challenge, null: false
      t.string :code_challenge_method, null: false, default: "S256"
      t.string :scopes, null: false, default: ""
      t.string :resource, null: false
      t.datetime :expires_at, null: false
      t.datetime :revoked_at
      t.timestamps
    end
    add_index :mcp_authorization_codes, :code_digest, unique: true

    create_table :mcp_access_tokens do |t|
      t.references :mcp_oauth_application, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false
      t.string :refresh_token_digest
      t.string :scopes, null: false, default: ""
      t.string :resource, null: false
      t.datetime :expires_at, null: false
      t.datetime :revoked_at
      t.timestamps
    end
    add_index :mcp_access_tokens, :token_digest, unique: true
    add_index :mcp_access_tokens, :refresh_token_digest, unique: true
  end
end
