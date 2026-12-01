# frozen_string_literal: true

module Accounts
  # One-off Studio authoring for coded preset motion (no ActiveRecord).
  # guide-promo: timeline + JSON export for handoff to hardcode later.
  class PresetsController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_preset

    # Absolute paths — avoid Brakeman File Access on send_file(model…).
    STICKER_PATHS = {
      "confused" => Rails.root.join("db/seed_assets/post_stickers/confused.png"),
      "idea" => Rails.root.join("db/seed_assets/post_stickers/idea.png"),
      "character" => Rails.root.join("db/seed_assets/post_stickers/character.png")
    }.freeze

    def show
      @animation = @preset.animation
      @sticker_urls = STICKER_PATHS.keys.index_with { |slug| sticker_preset_path(@preset, sticker: slug) }
    end

    def sticker
      path = case params[:sticker].to_s
      when "confused" then STICKER_PATHS.fetch("confused")
      when "idea" then STICKER_PATHS.fetch("idea")
      when "character" then STICKER_PATHS.fetch("character")
      else raise ActiveRecord::RecordNotFound
      end
      raise ActiveRecord::RecordNotFound unless path.file?

      send_file path, type: "image/png", disposition: "inline"
    end

    private

      def set_preset
        @preset = Preset.find(params[:slug])
      end
  end
end
