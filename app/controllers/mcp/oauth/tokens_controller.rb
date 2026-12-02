# frozen_string_literal: true

module Mcp
  module Oauth
    class TokensController < ActionController::Base
      skip_forgery_protection

      def create
        case params[:grant_type].to_s
        when "authorization_code" then issue_from_code
        when "refresh_token" then issue_from_refresh
        else
          render_oauth_error("unsupported_grant_type", "Only authorization_code and refresh_token are supported", :bad_request)
        end
      end

      private

      def issue_from_code
        application = find_application!
        return unless application

        code = McpAuthorizationCode.consume!(params[:code].to_s)
        unless code && code.mcp_oauth_application_id == application.id
          return render_oauth_error("invalid_grant", "Authorization code is invalid", :bad_request)
        end
        unless code.redirect_uri == params[:redirect_uri].to_s
          return render_oauth_error("invalid_grant", "redirect_uri mismatch", :bad_request)
        end
        unless McpAuth.pkce_challenge_valid?(
          verifier: params[:code_verifier].to_s,
          challenge: code.code_challenge,
          method: code.code_challenge_method
        )
          return render_oauth_error("invalid_grant", "PKCE verification failed", :bad_request)
        end

        resource = params[:resource].presence || code.resource
        unless resource == code.resource && resource == McpAuth.resource_url
          return render_oauth_error("invalid_target", "resource must be #{McpAuth.resource_url}", :bad_request)
        end

        tokens = McpAccessToken.issue!(
          application:,
          user: code.user,
          scopes: code.scope_list,
          resource:
        )
        render json: tokens.merge(token_type: "Bearer")
      end

      def issue_from_refresh
        application = find_application!
        return unless application

        resource = params[:resource].presence || McpAuth.resource_url
        unless resource == McpAuth.resource_url
          return render_oauth_error("invalid_target", "resource must be #{McpAuth.resource_url}", :bad_request)
        end

        tokens = McpAccessToken.refresh!(params[:refresh_token].to_s, application:)
        return render_oauth_error("invalid_grant", "Refresh token is invalid", :bad_request) unless tokens

        render json: tokens.merge(token_type: "Bearer")
      end

      def find_application!
        client_id, client_secret = client_credentials
        application = McpOauthApplication.find_by(client_id:)
        unless application
          render_oauth_error("invalid_client", "Unknown client", :unauthorized)
          return
        end
        unless application.authenticate_secret(client_secret)
          render_oauth_error("invalid_client", "Client authentication failed", :unauthorized)
          return
        end

        application
      end

      def client_credentials
        if request.authorization.to_s.start_with?("Basic ")
          decoded = Base64.decode64(request.authorization.split(" ", 2).last.to_s)
          id, secret = decoded.split(":", 2)
          [ id, secret ]
        else
          [ params[:client_id].to_s, params[:client_secret].presence ]
        end
      end

      def render_oauth_error(error, description, status)
        render json: { error:, error_description: description }, status:
      end
    end
  end
end
