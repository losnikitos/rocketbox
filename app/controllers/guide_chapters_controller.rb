# frozen_string_literal: true

class GuideChaptersController < ApplicationController
  def show
    @guide = Guide.published.includes(chapters: [ :rules, :callouts ]).friendly.find(params[:guide_slug])
    @chapter = @guide.chapters.includes(
      :callouts,
      rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } }
    ).friendly.find(params[:slug])
  rescue ActiveRecord::RecordNotFound
    redirect_to guides_path, alert: "That chapter could not be found."
  end
end
