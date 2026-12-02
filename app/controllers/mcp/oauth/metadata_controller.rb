# frozen_string_literal: true

module Mcp
  module Oauth
    class MetadataController < ActionController::Base
      skip_forgery_protection

      def authorization_server
        render json: McpAuth.authorization_server_metadata
      end
    end
  end
end
