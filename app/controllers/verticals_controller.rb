# frozen_string_literal: true

# Public marketing hub at /:vertical (barbershops, language-schools).
class VerticalsController < ApplicationController
  def show
    @vertical = Vertical.find_by_slug(params[:vertical])
    return head :not_found unless @vertical

    @landing = @vertical.landing
  end
end
