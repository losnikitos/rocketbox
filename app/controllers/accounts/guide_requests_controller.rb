# frozen_string_literal: true

module Accounts
  # Admin guide-request queue for BusinessAudit intake under /internal (?vertical=).
  # Images as folder grids; texts as an editable form. Mark inputs ready enqueues generation.
  class GuideRequestsController < ApplicationController
    include StudioScoped

    before_action :set_audit, only: %i[show update ready]

    PROFILE_FIELDS = %i[
      business_name business_description homepage_url address business_hours brand_voice name
    ].freeze

    MEDIA_GROUPS = [
      [ "Exterior", "exterior" ],
      [ "Interior", "interior" ],
      [ "Logo", "logo" ],
      [ "Business card", "business-card" ],
      [ "Customer", "customer" ],
      [ "Misc", "misc" ]
    ].freeze

    def index
      @audits = BusinessAudit.for_vertical(@vertical.slug)
        .includes(:user)
        .order(Arel.sql("submitted_at DESC NULLS LAST"), created_at: :desc)
    end

    def show
      load_request
    end

    def update
      ApplicationRecord.transaction do
        @audit.update!(audit_params)
        @user.update!(profile_params) if profile_params.present?
        sync_link!(:instagram, params.dig(:links, :instagram_url))
        sync_link!(:maps, params.dig(:links, :maps_url))
        sync_website_link!
      end

      redirect_to guide_request_path(@audit), notice: "Guide request saved."
    rescue ActiveRecord::RecordInvalid => e
      load_request
      flash.now[:alert] = e.record.errors.full_messages.to_sentence
      render :show, status: :unprocessable_entity
    end

    def ready
      @audit.inputs_ready!
      redirect_to guide_request_path(@audit), notice: "Inputs marked ready — generation queued."
    rescue ArgumentError => e
      redirect_to guide_request_path(@audit), alert: e.message
    end

    private

      def set_audit
        @audit = BusinessAudit.find(params[:id])
        @user = @audit.user
        return if @audit.vertical_slug == @vertical.slug

        redirect_to guide_request_path(@audit, vertical: @audit.vertical_slug) and return
      end

      def audit_params
        params.fetch(:business_audit, {}).permit(:wishes, :notes)
      end

      def profile_params
        params.fetch(:user, {}).permit(*PROFILE_FIELDS)
      end

      def load_request
        @user ||= @audit.user
        inbox = Folder.inbox
        media_scope = @user.library_media.joins(:folder).where(folders: { parent_id: inbox.id })
        @media_by_slug = media_scope.with_attached_file.includes(:folder).order(created_at: :desc).group_by { |m| m.folder.slug }
        @logo_media = @user.logo_media
        @links = @user.links.includes(:crawls).order(created_at: :desc)
        @instagram_url = instagram_link&.url
        @maps_url = maps_link&.url
        @media_groups = MEDIA_GROUPS
      end

      def instagram_link
        @links&.find { |link| instagram_url?(link.url) } ||
          @user.links.find { |link| instagram_url?(link.url) }
      end

      def maps_link
        @links&.find { |link| maps_url?(link.url) } ||
          @user.links.find { |link| maps_url?(link.url) }
      end

      def instagram_url?(url) = url.to_s.match?(/instagram\.com/i)

      def maps_url?(url)
        url.to_s.match?(%r{google\.(com/maps|maps)|maps\.google|maps\.app\.goo\.gl|goo\.gl/maps}i)
      end

      def sync_website_link!
        url = normalize_url(@user.homepage_url)
        return if url.blank?

        upsert_link!(url)
      end

      def sync_link!(kind, raw)
        url = kind == :instagram ? normalize_instagram(raw) : normalize_url(raw)
        existing = kind == :instagram ? instagram_link : maps_link

        if url.blank?
          existing&.destroy!
          return
        end

        if existing
          existing.update!(url:)
        else
          upsert_link!(url)
        end
      end

      def upsert_link!(url)
        link = @user.links.find_or_initialize_by(url:)
        link.source ||= "app"
        link.save!
      end

      def normalize_url(raw)
        value = raw.to_s.strip
        return if value.blank?
        return value if value.match?(%r{\Ahttps?://}i)

        "https://#{value}"
      end

      def normalize_instagram(raw)
        value = raw.to_s.strip
        return if value.blank?
        return normalize_url(value) if value.match?(%r{\Ahttps?://}i) || value.include?("instagram.com")

        "https://www.instagram.com/#{value.delete_prefix('@')}"
      end
  end
end
