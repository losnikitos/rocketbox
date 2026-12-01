# frozen_string_literal: true

module Accounts
  # One-off Studio authoring for coded preset motion (no ActiveRecord).
  # guide-promo: timeline + JSON export for handoff to hardcode later.
  class PresetsController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_preset

    STICKERS = %w[confused idea character].freeze

    def show
      @animation = @preset.animation
      @sticker_urls = STICKERS.index_with { |slug| sticker_preset_path(@preset, sticker: slug) }
    end

    def sticker
      raise ActiveRecord::RecordNotFound unless STICKERS.include?(params[:sticker].to_s)

      path = PostSticker.seed_asset_path("#{params[:sticker]}.png")
      raise ActiveRecord::RecordNotFound unless path.file?

      send_file path, type: "image/png", disposition: "inline"
    end

    private

      def set_preset
        @preset = Preset.find(params[:slug])
      end
  end
end
