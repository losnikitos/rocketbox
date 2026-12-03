# frozen_string_literal: true

class SignupsController < ApplicationController
  layout "auth"
  skip_before_action :authenticate

  def show
    # Remember product intent for the WA onboarding path (M3). Default: audit — SMM is paused.
    intent = params[:product_intent].presence_in(Product::KEYS) || Product::AUDIT
    session[:product_intent] = intent
    @product_intent = intent
    @whatsapp_url = "https://wa.me/#{WhatsappCloud.display_phone}?text=START"
  end
end
