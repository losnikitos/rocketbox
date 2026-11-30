# frozen_string_literal: true

module Accounts
  # Studio read-only browse of guides (incl. unpublished). Public site is GuidesController.
  class GuidesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    # Guide Markdown is public for coding agents (see docs/PRESET.md).
    skip_before_action :authenticate, :authenticate_admin!, if: :markdown?
    before_action :set_guide, only: :show

    def index
      @guides = Guide.order(:title).includes(:chapters)
    end

    def show
      respond_to do |format|
        format.html
        format.md
      end
    end

    private

      def set_guide
        # HTML show needs examples for the extended body; Markdown dump needs blobs too.
        @guide = Guide.includes(
          chapters: [
            :callouts,
            { rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } } }
          ]
        ).friendly.find(params[:slug])
      end

      # The action is checked here: `only:` beside `if:` on a skip would skip for every show.
      def markdown?
        action_name == "show" && request.format.md?
      end
  end
end
