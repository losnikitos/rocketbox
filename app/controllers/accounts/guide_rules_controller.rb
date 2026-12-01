# frozen_string_literal: true

module Accounts
  class GuideRulesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!

    def show
      @guide = Guide.includes(chapters: :rules).friendly.find(params[:studio_guide_slug])
      @chapter = @guide.chapters.friendly.find(params[:chapter_slug])
      @rule = @chapter.rules.includes(examples: { before_image_attachment: :blob, after_image_attachment: :blob }).find_by!(number: params[:number])
    end
  end
end
