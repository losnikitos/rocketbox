# frozen_string_literal: true

module Accounts
  # Studio read-only browse of guides for one vertical (incl. unpublished). Public site is GuidesController.
  # Edit via ActiveAdmin / rails runner / agents — no Studio CRUD UI.
  class GuidesController < ApplicationController
    include StudioScoped

    before_action :set_guide, only: :show

    def index
      @guides = Guide.for_vertical(@vertical.slug).order(:title).includes(:chapters)
    end

    def show
    end

    private

      def set_guide
        @guide = Guide.for_vertical(@vertical.slug).includes(
          chapters: [
            :callouts,
            { rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } } }
          ]
        ).friendly.find(params[:slug])
      end
  end
end
