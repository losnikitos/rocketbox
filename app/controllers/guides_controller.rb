# frozen_string_literal: true

# Public guides under /:vertical/guides (scoped by Guide#vertical_slug).
class GuidesController < ApplicationController
  before_action :set_vertical
  # Agent Markdown (prompts + examples) is public; HTML is published guides only.
  before_action :set_guide_for_markdown, only: :show, if: :markdown?

  def index
    @guides = Guide.published.for_vertical(@vertical.slug).order(:title)
  end

  def show
    respond_to do |format|
      format.html do
        @guide = Guide.published.for_vertical(@vertical.slug)
          .includes(chapters: [ :rules, :callouts ]).friendly.find(params[:slug])
      rescue ActiveRecord::RecordNotFound
        redirect_to vertical_guides_path(@vertical), alert: "That guide could not be found."
      end
      format.md
    end
  end

  private

    def set_vertical
      @vertical = Vertical.find_by_slug(params[:vertical])
      head :not_found unless @vertical
    end

    def set_guide_for_markdown
      @guide = Guide.for_vertical(@vertical.slug).includes(
        chapters: [
          :callouts,
          { rules: { examples: { before_image_attachment: :blob, after_image_attachment: :blob } } }
        ]
      ).friendly.find(params[:slug])
    end

    def markdown?
      action_name == "show" && request.format.md?
    end
end
