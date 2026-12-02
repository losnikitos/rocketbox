# frozen_string_literal: true

# Loads :vertical from /studio/:vertical and remembers it (cookie + admin user).
module StudioScoped
  extend ActiveSupport::Concern

  COOKIE = :studio_vertical

  included do
    layout "app"
    before_action :authenticate_admin!, unless: :markdown?
    before_action :set_studio_vertical
    helper_method :current_vertical
  end

  private

    def set_studio_vertical
      @vertical = Vertical.find(params[:vertical])
      cookies.permanent.signed[COOKIE] = @vertical.slug
      if Current.user&.admin? && Current.user.studio_vertical_slug != @vertical.slug
        Current.user.update_column(:studio_vertical_slug, @vertical.slug)
      end
    rescue ActiveRecord::RecordNotFound
      redirect_to studio_path, alert: "Unknown vertical."
    end

    def current_vertical = @vertical

    def markdown?
      false
    end
end
