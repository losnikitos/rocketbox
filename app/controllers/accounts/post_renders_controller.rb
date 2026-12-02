# frozen_string_literal: true

module Accounts
  class PostRendersController < ApplicationController
    include StudioScoped

    def show
      render_row = PostRender.joins(:post).merge(Post.for_vertical(@vertical.slug)).find(params[:id])
      return head :not_found unless render_row.done? && render_row.file.attached?

      redirect_to rails_blob_path(render_row.file, disposition: "attachment")
    end
  end
end
