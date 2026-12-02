# frozen_string_literal: true

module Studio
  # /studio — last vertical or picker. Vertical home is /studio/:vertical.
  class HomesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!

    def show
      slug = remembered_vertical_slug
      if slug && Vertical.find_by_slug(slug)
        redirect_to studio_vertical_path(slug)
      else
        @verticals = Vertical.all
      end
    end

    private

      def remembered_vertical_slug
        Current.user&.studio_vertical_slug.presence || cookies.signed[StudioScoped::COOKIE].presence
      end
  end
end
