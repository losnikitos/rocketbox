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

      # Literal path so Studio :vertical default_url_options are not appended as a query.
      redirect_to "/sign_in" unless Current.session
    end

    # Admins always carry the viewed business in /app URLs so links are shareable.
    # Studio lives under /studio/:vertical — no ?account=; vertical comes from the path (and cookie).
    # Controllers that also exist outside Studio (public guides / guide_chapters under /:vertical/guides)
    # must not be listed by controller_name alone — use the /studio path prefix for those.
    STUDIO_CONTROLLERS = %w[
      posts media_banks articles guide_rules presets
      post_renders post_transitions homes
    ].freeze

    def admin_in_app?
      Current.user&.admin? && request.path.start_with?("/app")
    end

    def studio?
      request.path.start_with?("/studio") || STUDIO_CONTROLLERS.include?(controller_name)
    end

    def default_url_options
      opts = super
      if studio? && params[:vertical].present?
        opts = opts.merge(vertical: params[:vertical])
      end
      return opts unless admin_in_app?
      return opts if studio?

      opts.merge(account: Current.account.id)
    end

    def require_account_param
      return if studio?
      return unless admin_in_app? && request.get?

      return if params[:account].to_s == Current.account.id.to_s

      redirect_to "#{request.path}?#{request.query_parameters.merge("account" => Current.account.id).to_query}"
    end

    # Active Admin (config.authentication_method / current_user_method)
    def authenticate_admin!
      return if Current.user&.admin?

      # Literal path so Studio default_url_options (:vertical) are not appended as ?vertical=.
      redirect_to "/", alert: "You do not have access to the admin."
    end

    def current_admin_user
      Current.user if Current.user&.admin?
    end

    # Public HTML pages that do not require a session (same shell as the rest of the app).
    def allow_public_access?
      return true if request.path == "/" && (request.get? || request.head?)
      return true if controller_name == "documents" && action_name == "show" && (request.get? || request.head?)
      return true if controller_name == "verticals" && action_name == "show" && (request.get? || request.head?)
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
