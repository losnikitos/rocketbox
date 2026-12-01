# frozen_string_literal: true

class GuidesController < ApplicationController
  # Agent Markdown (prompts + examples) is public; HTML is published guides only.
  before_action :set_guide_for_markdown, only: :show, if: :markdown?

  def index
    @guides = Guide.published.order(:title)
  end

  def show
    respond_to do |format|
      format.html do
        @guide = Guide.published.includes(chapters: [ :rules, :callouts ]).friendly.find(params[:slug])
      rescue ActiveRecord::RecordNotFound
        redirect_to guides_path, alert: "That guide could not be found."
      end
      format.md
    end
  end

  private

    def set_guide_for_markdown
      @guide = Guide.includes(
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
