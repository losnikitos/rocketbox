# frozen_string_literal: true

module Accounts
  class GuideRulesController < ApplicationController
    include StudioScoped

    def show
      @guide = Guide.for_vertical(@vertical.slug).includes(chapters: :rules).friendly.find(params[:slug])
      @chapter = @guide.chapters.friendly.find(params[:chapter_slug])
      @rule = @chapter.rules.includes(GuideRule.content_includes).find_by!(number: params[:number])
    end
  end
end
