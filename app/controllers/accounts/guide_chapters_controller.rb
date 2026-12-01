# frozen_string_literal: true

module Accounts
  class GuideChaptersController < ApplicationController
    layout "app"

    before_action :authenticate_admin!

    def show
      @guide = Guide.includes(chapters: [ :rules, :callouts ]).friendly.find(params[:studio_guide_slug])
      @chapter = @guide.chapters
        .includes(
          :callouts,
          rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } }
        )
        .friendly.find(params[:slug])
    end
  end
end
