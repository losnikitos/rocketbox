# frozen_string_literal: true

module Mcp
  module Oauth
    class RegistrationsController < ActionController::Base
      skip_forgery_protection

      def create
        payload = params.permit(
          :client_name, :token_endpoint_auth_method,
          redirect_uris: []
        ).to_h.symbolize_keys

        redirect_uris = Array(payload[:redirect_uris]).presence || Array(params[:redirect_uris])
        app = McpOauthApplication.register!(
          redirect_uris:,
          client_name: payload[:client_name],
          token_endpoint_auth_method: payload[:token_endpoint_auth_method] || "none"
        )
        render json: app.as_registration_response, status: :created
      rescue ArgumentError => e
        render json: { error: "invalid_client_metadata", error_description: e.message }, status: :bad_request
      end
    end
  end
end
