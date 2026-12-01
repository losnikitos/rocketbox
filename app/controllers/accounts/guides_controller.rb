# frozen_string_literal: true

module Accounts
  # Studio read-only browse of guides (incl. unpublished). Public site is GuidesController.
  # Edit via ActiveAdmin / rails runner / agents — no Studio CRUD UI.
  class GuidesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_guide, only: :show

    def index
      @guides = Guide.order(:title).includes(:chapters)
    end

    def show
    end

    private

      def set_guide
        @guide = Guide.includes(
          chapters: [
            :callouts,
            { rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } } }
          ]
        ).friendly.find(params[:slug])
      end
  end
end
