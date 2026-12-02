# frozen_string_literal: true

module Accounts
  class GuideRulesController < ApplicationController
    include StudioScoped

    def show
      @guide = Guide.for_vertical(@vertical.slug).includes(chapters: :rules).friendly.find(params[:slug])
      @chapter = @guide.chapters.friendly.find(params[:chapter_slug])
      @rule = @chapter.rules.includes(examples: { before_image_attachment: :blob, after_image_attachment: :blob }).find_by!(number: params[:number])
    end
  end
end
