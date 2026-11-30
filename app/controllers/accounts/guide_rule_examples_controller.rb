# frozen_string_literal: true

module Accounts
  class GuideRuleExamplesController < ApplicationController
    layout "app"

    before_action :authenticate_admin!
    before_action :set_rule
    before_action :set_example, only: %i[edit update destroy]

    def new
      @example = @rule.examples.new
    end

    def create
      @example = @rule.examples.new(example_params.except(:before_image, :after_image))
      attach_images(@example)
      if @example.save
        redirect_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number), notice: "Example added."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      @example.assign_attributes(example_params.except(:before_image, :after_image))
      attach_images(@example)
      if @example.save
        redirect_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number), notice: "Example saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @example.destroy!
      redirect_to studio_guide_chapter_rule_path(@guide, @chapter, @rule.number), notice: "Example removed."
    end

    private

    def set_rule
      @guide = Guide.includes(chapters: :rules).friendly.find(params[:studio_guide_slug])
      @chapter = @guide.chapters.friendly.find(params[:chapter_slug])
      @rule = @chapter.rules.find_by!(number: params[:rule_number])
    end

    def set_example
      @example = @rule.examples.find(params[:id])
    end

    def example_params
      params.expect(guide_rule_example: [ :before_description, :after_description, :before_image, :after_image ])
    end

    def attach_images(example)
      attrs = example_params
      example.before_image.attach(attrs[:before_image]) if attrs[:before_image].present?
      example.after_image.attach(attrs[:after_image]) if attrs[:after_image].present?
    end
  end
end
