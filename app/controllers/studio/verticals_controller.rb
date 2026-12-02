# frozen_string_literal: true

module Studio
  # /studio/:vertical — hub for one vertical's Studio tools.
  class VerticalsController < ApplicationController
    include StudioScoped

    def show
      # StudioScoped already set @vertical / cookie.
    end
  end
end
