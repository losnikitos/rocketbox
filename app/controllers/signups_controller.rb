# frozen_string_literal: true

class SignupsController < ApplicationController
  layout "auth"
  skip_before_action :authenticate

  def show
    # Remember product intent for the WA onboarding path. Default: audit — SMM is paused.
    # /sign_up?vertical=barbershops (and audit CTAs) also aim at Product = audit.
    intent = params[:product_intent].presence_in(Product::KEYS) || Product::AUDIT
    session[:product_intent] = intent
    if BusinessAudit::VERTICAL_SLUGS.include?(params[:vertical].to_s)
      session[:vertical] = params[:vertical]
    end
    @product_intent = intent
    @whatsapp_url = "https://wa.me/#{WhatsappCloud.display_phone}?text=START"
  end
end
