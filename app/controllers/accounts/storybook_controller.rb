# frozen_string_literal: true

module Accounts
  # Admin-only graveyard for parked public SMM landings (home + vertical hubs).
  # Renderable under /internal/storybook so the old sales pitch stays viewable while
  # public `/` and `/:vertical` stay half-empty for the audit GTM.
  class StorybookController < ApplicationController
    layout "app"
    before_action :authenticate_admin!

    PAGES = {
      "home" => "Home (SMM)",
      "barbershops" => "Barbershops hub (SMM)",
      "language-schools" => "Language schools hub (SMM)"
    }.freeze

    def index
      @pages = PAGES
    end

    def show
      @page = params[:page].to_s
      return head :not_found unless PAGES.key?(@page)

      case @page
      when "home"
        render :home, layout: "application"
      else
        @vertical = Vertical.find(@page)
        @landing = @vertical.landing
        @guide = Guide.published.for_vertical(@vertical.slug).order(:title).first
        render :vertical, layout: "application"
      end
    end
  end
end
