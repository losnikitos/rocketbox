# frozen_string_literal: true

module Accounts
  # Shared reference photos (Folder.bank) for Studio — browse, filter, upload, tag, delete.
  # Posts pick items by id via the source dropdown.
  class MediaBanksController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_media, only: %i[show update destroy]

    # Tags that classify the shot, not the business (shop slug).
    CATEGORY_TAGS = %w[barbershop storefront exterior interior logo].freeze

    def index
      @tag = Tag.find_by(id: params[:tag_id]) if params[:tag_id].present?
      media = LibraryMedia.bank.with_attached_file.includes(:tags).order(created_at: :desc)
      media = media.tagged_all([ @tag.id ]) if @tag
      @items = media.to_a
      @groups = @items.group_by { bank_business_label(it) }.sort_by(&:first)
      @tag_counts = Tag.joins(:library_media).merge(LibraryMedia.bank).group(:id).count
      @tags = Tag.ordered.select { @tag_counts[it.id] }
    end

    def show
      siblings = LibraryMedia.bank.with_attached_file.includes(:tags).order(created_at: :desc).to_a
      i = siblings.index(@media)
      @prev = siblings[i - 1] if i&.positive?
      @next = siblings[i + 1] if i && i < siblings.size - 1
    end

    def create
      files = Array(params[:files]).compact_blank
      if files.empty?
        redirect_to media_banks_path(tag_id: params[:tag_id].presence), alert: "Choose at least one image." and return
      end

      created = files.map do |file|
        LibraryMedia.create!(kind: "photo", folder: Folder.bank).tap { it.file.attach(file) }
      end
      path = created.one? ? media_bank_path(created.first) : media_banks_path(tag_id: params[:tag_id].presence)
      redirect_to path, notice: "Uploaded #{created.size} #{'image'.pluralize(created.size)}."
    end

    def update
      attrs = params.expect(library_media: [ tag_ids: [] ])
      if @media.update(attrs)
        head :no_content
      else
        redirect_to media_bank_path(@media), alert: @media.errors.full_messages.to_sentence
      end
    end

    def destroy
      siblings = LibraryMedia.bank.order(created_at: :desc).to_a
      i = siblings.index(@media)
      neighbour = i && (siblings[i + 1] || (i.positive? ? siblings[i - 1] : nil))

      label = bank_business_label(@media)
      slug = bank_business_slug(label)
      remaining = bank_group_remaining(@media, label:)

      @media.destroy!
      # Show-page delete (Del key / header) continues to the next/prev item so the URL updates.
      if params[:continue].present?
        path = neighbour ? media_bank_path(neighbour) : media_banks_path
        redirect_to path, notice: "Deleted."
        return
      end

      # Index delete: remove the tile in place so Turbo does not navigate (and jump to top).
      respond_to do |format|
        format.turbo_stream do
          streams = [ turbo_stream.remove(@media) ]
          streams << if remaining.zero?
            turbo_stream.remove(slug)
          else
            turbo_stream.update("#{slug}-count", "(#{remaining})")
          end
          render turbo_stream: streams
        end
        format.html { redirect_to media_banks_path(tag_id: params[:tag_id].presence), notice: "Deleted." }
      end
    end

    private

      def set_media
        @media = LibraryMedia.bank.with_attached_file.includes(:tags).find(params[:id])
      end

      def bank_business_label(media)
        name = media.tags.map(&:name).find { CATEGORY_TAGS.exclude?(it) }
        name&.tr("-", " ")&.sub(/\A\d+\s*/, "")&.titleize || "Untagged"
      end
      helper_method :bank_business_label

      def bank_business_slug(label) = label.parameterize
      helper_method :bank_business_slug

      # How many bank items share this shop group on the current index filter (after this delete).
      def bank_group_remaining(media, label:)
        tag = Tag.find_by(id: params[:tag_id]) if params[:tag_id].present?
        scope = LibraryMedia.bank.includes(:tags)
        scope = scope.tagged_all([ tag.id ]) if tag
        scope.where.not(id: media.id).count { bank_business_label(it) == label }
      end
  end
end
