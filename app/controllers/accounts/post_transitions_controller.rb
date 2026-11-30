# frozen_string_literal: true

module Accounts
  # Upload / clear the video for one Studio Post transition scene.
  class PostTransitionsController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_post

    def update
      transition = @post.transition_for!(params[:position])
      unless params[:video].present?
        return redirect_to(preview_path, alert: "Choose a video to upload.")
      end

      transition.video.attach(params[:video])
      @post.invalidate_renders!
      redirect_to preview_path(scene: "transition-#{transition.position}"), notice: "Transition video uploaded."
    end

    def destroy
      transition = @post.transition_at(params[:position])
      if transition
        transition.video.purge if transition.video.attached?
        transition.destroy!
        @post.invalidate_renders!
      end
      redirect_to preview_path(scene: "transition-#{params[:position]}"), notice: "Transition video removed."
    end

    private

      def set_post
        @post = Post.find(params[:post_id])
      end

      def preview_path(scene: params[:scene])
        post_path(@post, view: "preview", scene:)
      end
  end
end
