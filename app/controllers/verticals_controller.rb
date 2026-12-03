# frozen_string_literal: true

# Public marketing hub at /:vertical (barbershops, language-schools).
class VerticalsController < ApplicationController
  def show
    @vertical = Vertical.find_by_slug(params[:vertical])
    return head :not_found unless @vertical

    # One published guide per vertical; cover lives on this hub (no guides index).
    @guide = Guide.published.for_vertical(@vertical.slug).order(:title).first
  end
end
