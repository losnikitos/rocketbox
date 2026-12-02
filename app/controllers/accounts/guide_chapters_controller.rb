# frozen_string_literal: true

module Accounts
  class GuideChaptersController < ApplicationController
    include StudioScoped

    def show
      @guide = Guide.for_vertical(@vertical.slug).includes(chapters: [ :rules, :callouts ]).friendly.find(params[:slug])
      @chapter = @guide.chapters
        .includes(
          :callouts,
          rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } }
        )
        .friendly.find(params[:chapter_slug])
    end
  end
end
