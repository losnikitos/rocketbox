# frozen_string_literal: true

# Public semantic search for a vertical guide (chapters + rules).
class GuideSearchesController < ApplicationController
  before_action :set_vertical
  before_action :set_guide

  def show
    @query = params[:q].to_s.strip
    @results = search_results(limit: GuideSearch::Query::DEFAULT_LIMIT)
  end

  def suggestions
    results = search_results(limit: GuideSearch::Query::SUGGESTION_LIMIT)
    render json: {
      query: params[:q].to_s.strip,
      results: results.map { |result| serialize(result) }
    }
  end

  private

    def set_vertical
      @vertical = Vertical.find_by_slug(params[:vertical])
      head :not_found unless @vertical
    end

    def set_guide
      @guide = Guide.published.for_vertical(@vertical.slug)
        .includes(chapters: :rules).friendly.find(params[:guide_slug])
    rescue ActiveRecord::RecordNotFound
      if action_name == "suggestions"
        head :not_found
      else
        redirect_to vertical_path(@vertical), alert: "That guide could not be found."
      end
    end

    def search_results(limit:)
      GuideSearch::Query.call(guide: @guide, query: params[:q], limit:)
    end

    def serialize(result)
      record = result.record
      chapter = record.is_a?(GuideRule) ? record.chapter : record
      {
        kind: result.kind,
        title: result.title,
        snippet: result.snippet,
        score: result.score.round(4),
        url: vertical_guide_chapter_path(@vertical, @guide, chapter, anchor: result.url_fragment)
      }
    end
end
