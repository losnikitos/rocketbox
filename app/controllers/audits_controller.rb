# frozen_string_literal: true

# Public marketing landing for the barbershop business audit at /:vertical/audit.
class AuditsController < ApplicationController
  skip_before_action :authenticate

  before_action :set_vertical

  def show
    @guide = Guide.published.find_by(slug: @vertical.guide_slug)
    @examples = if @guide
      GuideRuleExample
        .joins(guide_rule: :guide)
        .where(guides: { id: @guide.id })
        .includes(:guide_rule, before_image_attachment: :blob, after_image_attachment: :blob)
        .order(:position, :id)
        .limit(3)
    else
      GuideRuleExample.none
    end
  end

  private

    def set_vertical
      slug = params[:vertical].to_s
      return head :not_found unless BusinessAudit::VERTICAL_SLUGS.include?(slug)

      @vertical = Vertical.find(slug)
    end

    def allow_public_access?
      true
    end
end
