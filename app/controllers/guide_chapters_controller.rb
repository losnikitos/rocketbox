# frozen_string_literal: true

# Public guide chapters under /:vertical/guides/:guide_slug/:slug.
class GuideChaptersController < ApplicationController
  before_action :set_vertical

  def show
    @guide = Guide.published.for_vertical(@vertical.slug)
      .includes(chapters: [ :rules, :callouts ]).friendly.find(params[:guide_slug])
    @chapter = @guide.chapters.includes(
      :callouts,
      rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } }
    ).friendly.find(params[:slug])
  rescue ActiveRecord::RecordNotFound
    redirect_to vertical_guides_path(@vertical), alert: "That chapter could not be found."
  end

  private

    def set_vertical
      @vertical = Vertical.find_by_slug(params[:vertical])
      head :not_found unless @vertical
    end
end
