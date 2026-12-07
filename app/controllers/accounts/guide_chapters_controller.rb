# frozen_string_literal: true

module Accounts
  class GuideChaptersController < ApplicationController
    include StudioScoped

    def show
      @guide = Guide.for_vertical(@vertical.slug).includes(chapters: [ :rules, :callouts ]).friendly.find(params[:slug])
      @chapter = @guide.chapters
        .includes(
          :callouts,
          rules: GuideRule.content_includes
        )
        .friendly.find(params[:chapter_slug])
    end
  end
end
