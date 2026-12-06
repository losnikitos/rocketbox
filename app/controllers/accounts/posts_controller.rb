# frozen_string_literal: true

module Accounts
  class PostsController < ApplicationController
    include StudioScoped

    # Post Markdown is public for coding agents (see docs/POST_FRAMES.md).
    skip_before_action :authenticate, :authenticate_admin!, if: :markdown?
    skip_before_action :authenticate, :authenticate_admin!, only: :canvas
    before_action :set_post, only: %i[show edit update destroy canvas render_video]
    before_action :set_scene, only: %i[canvas]

    def index
      Post.ensure_defaults!(@vertical.slug)
      @posts = Post.for_vertical(@vertical.slug).includes(frames: { file_attachment: :blob }).order(created_at: :desc)
    end

    def show
      respond_to do |format|
        format.html do
          @renders = @post.renders.order(created_at: :desc)
          @post.transitions.load
          load_guide_rules if frames_view?
        end
        format.md do
          load_guide_rules
          @guide = @preset.try(:guide)
          @source = @post.source_media
        end
      end
    end

    def new
      preset = Preset.find(params[:preset].presence || Preset::GuidePromo::SLUG)
      @post = Post.new(preset.default_post_attrs.merge(vertical_slug: @vertical.slug))
      @preset = preset
    end

    def create
      @post = Post.new(post_params.merge(vertical_slug: @vertical.slug))
      @post.rules = normalize_rules(@post.rules)
      @preset = @post.preset rescue Preset::GuidePromo.new
      if @post.save
        redirect_to post_path(@post)
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      redirect_to post_path(@post)
    end

    def update
      attrs = post_params
      attrs[:rules] = normalize_rules(attrs[:rules])
      if @post.update(attrs)
        redirect_to post_path(@post, view: (params[:view] if studio_view?))
      else
        @renders = @post.renders.order(created_at: :desc)
        load_guide_rules if frames_view?
        flash.now[:alert] = @post.errors.full_messages.to_sentence
        render :show, status: :unprocessable_entity
      end
    end

    def destroy
      @post.destroy!
      redirect_to posts_path, notice: "Post deleted."
    end

    def canvas
      render layout: false, locals: { animate: @preset.animated?(@scene) && params[:animate] != "false" }
    end

    def render_video
      source = @post.source.to_s.strip
      return redirect_to(post_path(@post, view: (params[:view] if studio_view?)), alert: "Set a source image before rendering.") if source.blank?

      render_row = @post.renders.create!(status: :pending)
      PostRenderJob.perform_later(render_row)
      redirect_to post_path(@post, view: (params[:view] if studio_view?)), notice: "Rendering…"
    end

    private

      def set_post
        @post = Post.for_vertical(@vertical.slug).find(params[:id])
        @preset = @post.preset
      end

      def set_scene
        @scene = if params[:scene].present?
          @post.find_scene(params[:scene])
        else
          @post.scenes.first
        end
      end

      def markdown?
        action_name == "show" && request.format.md?
      end

      # Preview (default / continuous) | Scenes (filmstrip) | Frames (still versions).
      def studio_view
        case params[:view].to_s
        when "scenes" then :scenes
        when "frames" then :frames
        else :preview
        end
      end
      helper_method :studio_view

      # Non-default views keep `view=` in redirects/forms; Preview omits it.
      def studio_view? = studio_view != :preview
      helper_method :studio_view?

      def scenes_view? = studio_view == :scenes
      helper_method :scenes_view?

      def preview_view? = studio_view == :preview
      helper_method :preview_view?

      def frames_view? = studio_view == :frames
      helper_method :frames_view?

      def load_guide_rules
        guide = @preset.try(:guide)
        @rules = guide ? guide.rules.includes(:chapter).where(number: @post.rules_list).index_by(&:number) : {}
      end

      def post_params
        params.require(:post).permit(:preset_slug, :source, rules: [])
      end

      def normalize_rules(raw)
        Array(raw).map(&:to_i).uniq.select { it.positive? }
      end
  end
end
