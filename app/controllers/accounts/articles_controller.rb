# frozen_string_literal: true

module Accounts
  # Studio library of markdown articles for one vertical. HTML for admins; .md for agents.
  class ArticlesController < ApplicationController
    include StudioScoped

    skip_before_action :authenticate, :authenticate_admin!, if: :markdown?
    before_action :set_article, only: %i[show destroy]

    def index
      @articles = Article.for_vertical(@vertical.slug).ordered.includes(:topics).with_attached_images
      @topics = ArticleTopic.ordered.includes(articles: [ :topics, { images_attachments: :blob } ])
      @untagged = @articles.select { it.topics.empty? }
      respond_to do |format|
        format.html
        format.md
      end
    end

    def show
      respond_to do |format|
        format.html
        format.md
      end
    end

    def destroy
      @article.destroy!
      redirect_to articles_path, notice: "Deleted."
    end

    private

      def set_article
        @article = Article.for_vertical(@vertical.slug).includes(:topics).with_attached_images.with_attached_original.friendly.find(params[:slug])
      end

      def markdown?
        action_name.in?(%w[index show]) && request.format.md?
      end
  end
end
