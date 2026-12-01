class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :set_current_request_details
  before_action :resume_session
  before_action :set_current_account
  before_action :set_footer_documents
  before_action :authenticate
  before_action :require_account_param

  private
    def resume_session
      if session_record = Session.find_by_id(cookies.signed[:session_token])
        Current.session = session_record
      end
    end

    def set_current_account
      return unless Current.user&.admin?

      session[:account_user_id] = params[:account] if params[:account].present?
      id = session[:account_user_id]
      return if id.blank?

      account = User.find_by(id: id)
      if account
        Current.account = account
      else
        session.delete(:account_user_id)
      end
    end

    def authenticate
      return if allow_public_access?

      redirect_to sign_in_path unless Current.session
    end

    # Admins always carry the viewed business in /app URLs so links are shareable.
    # Studio (Posts, Media bank, Articles, Guides, Presets) is global — session holds the account; no ?account=.
    STUDIO_CONTROLLERS = %w[
      posts media_banks articles guides guide_chapters guide_rules presets
      post_renders post_transitions
    ].freeze

    def admin_in_app?
      Current.user&.admin? && request.path.start_with?("/app")
    end

    def studio?
      STUDIO_CONTROLLERS.include?(controller_name)
    end

    def default_url_options
      return super unless admin_in_app?
      return super if studio?

      super.merge(account: Current.account.id)
    end

    def require_account_param
      return unless admin_in_app? && request.get?

      if studio?
        return if params[:account].blank?

        # Consume ?account= into the session (set_current_account), then drop it from the URL.
        query = request.query_parameters.except("account")
        redirect_to query.any? ? "#{request.path}?#{query.to_query}" : request.path
        return
      end

      return if params[:account].to_s == Current.account.id.to_s

      redirect_to "#{request.path}?#{request.query_parameters.merge("account" => Current.account.id).to_query}"
    end

    # Active Admin (config.authentication_method / current_user_method)
    def authenticate_admin!
      redirect_to root_path, alert: "You do not have access to the admin." unless Current.user&.admin?
    end

    def current_admin_user
      Current.user if Current.user&.admin?
    end

    # Public HTML pages that do not require a session (same shell as the rest of the app).
    def allow_public_access?
      return true if request.path == "/" && (request.get? || request.head?)
      return true if controller_name == "documents" && action_name == "show" && (request.get? || request.head?)
      return true if controller_name == "use_cases" && action_name == "show" && (request.get? || request.head?)
      return true if controller_name == "pricing" && action_name == "show" && (request.get? || request.head?)
      return true if controller_name == "guides" && %w[index show].include?(action_name) && (request.get? || request.head?)
      return true if controller_name == "guide_chapters" && action_name == "show" && (request.get? || request.head?)
      false


    end


    def set_current_request_details
      Current.user_agent = request.user_agent
      Current.ip_address = request.ip
    end

    def set_footer_documents
      @footer_documents = Document.published.order(:title)
    end

    def autosave_request?
      request.headers["X-Autosave"].present?
    end

    def render_autosave_error(record)
      render json: {
        error: record.errors.full_messages.to_sentence.presence || "Couldn't save."
      }, status: :unprocessable_entity
    end
end
