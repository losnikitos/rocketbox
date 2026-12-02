# frozen_string_literal: true

module Mcp
  module Oauth
    # Browser OAuth authorize + consent for Studio MCP clients (Cursor, etc.).
    class AuthorizationsController < ApplicationController
      layout "mcp_oauth"
      skip_before_action :require_account_param
      # Consent is gated by require_admin_session! (session cookie); skip the generic redirect.
      skip_before_action :authenticate
      before_action :require_admin_session!, only: %i[new create]
      before_action :load_authorization_request, only: %i[new create]

      def new
        @scopes = @requested_scopes
      end

      def create
        unless params[:approve].to_s == "1"
          return redirect_to_client_error("access_denied", "The user denied the request")
        end

        code = McpAuthorizationCode.issue!(
          application: @application,
          user: Current.user,
          redirect_uri: @redirect_uri,
          code_challenge: @code_challenge,
          code_challenge_method: @code_challenge_method,
          scopes: @requested_scopes,
          resource: @resource
        )
        redirect_to redirect_with_params(@redirect_uri, code:, state: params[:state]), allow_other_host: true
      end

      private

      def require_admin_session!
        unless Current.session
          store_location
          redirect_to sign_in_path, alert: "Sign in as a Rocketbox admin to authorize MCP."
          return
        end
        return if Current.user&.admin?

        redirect_to root_path, alert: "Studio MCP requires an admin account."
      end

      def store_location
        session[:mcp_oauth_return] = request.fullpath
      end

      def load_authorization_request
        @application = McpOauthApplication.find_by(client_id: params[:client_id].to_s)
        return redirect_to root_path, alert: "Unknown OAuth client." unless @application

        @redirect_uri = params[:redirect_uri].to_s
        unless @application.allows_redirect_uri?(@redirect_uri)
          return redirect_to root_path, alert: "redirect_uri is not registered for this client."
        end

        if params[:response_type].to_s != "code"
          return redirect_to_client_error("unsupported_response_type", "Only response_type=code is supported")
        end

        @code_challenge = params[:code_challenge].to_s
        @code_challenge_method = params[:code_challenge_method].presence || "S256"
        if @code_challenge.blank? || @code_challenge_method != "S256"
          return redirect_to_client_error("invalid_request", "PKCE S256 is required")
        end

        @resource = params[:resource].presence || McpAuth.resource_url
        unless @resource == McpAuth.resource_url
          return redirect_to_client_error("invalid_target", "resource must be #{McpAuth.resource_url}")
        end

        begin
          @requested_scopes = McpAuth.normalize_scopes(params[:scope])
        rescue ArgumentError => e
          redirect_to_client_error("invalid_scope", e.message)
        end
      end

      def redirect_to_client_error(error, description)
        redirect_to redirect_with_params(
          @redirect_uri,
          error:,
          error_description: description,
          state: params[:state]
        ), allow_other_host: true
      end

      def redirect_with_params(uri, **values)
        parsed = URI.parse(uri)
        query = Rack::Utils.parse_query(parsed.query)
        values.each { |k, v| query[k.to_s] = v if v.present? }
        parsed.query = query.to_query.presence
        parsed.to_s
      end
    end
  end
end
