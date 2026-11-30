# frozen_string_literal: true

module Accounts
  # Studio read-only browse of guides (incl. unpublished). Public site is GuidesController.
  class GuidesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    # Guide Markdown is public for coding agents (see docs/PRESET.md).
    skip_before_action :authenticate, :authenticate_admin!, :require_account_param, if: :markdown?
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
        scope = if request.format.md?
          Guide.includes(chapters: { rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } } })
        else
          Guide.includes(chapters: :rules)
        end
        @guide = scope.friendly.find(params[:slug])
      end

      # The action is checked here: `only:` beside `if:` on a skip would skip for every show.
      def markdown?
        action_name == "show" && request.format.md?
      end
  end
end
