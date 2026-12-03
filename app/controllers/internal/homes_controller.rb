# frozen_string_literal: true

module Internal
  # /internal — remembered vertical hub, or vertical picker.
  class HomesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!

    def show
      slug = params[:vertical].presence || remembered_vertical_slug
      if slug && (@vertical = Vertical.find_by_slug(slug))
        remember!(@vertical)
      else
        @verticals = Vertical.all
      end
    end

    private

      def remembered_vertical_slug
        Current.user&.studio_vertical_slug.presence || cookies.signed[StudioScoped::COOKIE].presence
      end

      def remember!(vertical)
        cookies.permanent.signed[StudioScoped::COOKIE] = vertical.slug
        if Current.user.studio_vertical_slug != vertical.slug
          Current.user.update_column(:studio_vertical_slug, vertical.slug)
        end
      end
  end
end
