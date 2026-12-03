# frozen_string_literal: true

# Internal Studio routes are /internal/…?vertical=. Inject Vertical.default when tests omit it
# (media_banks_url, media_bank_path(@media), preset_url("guide-promo"), …).
module StudioRoutesTestHelper
  def studio_v = Vertical.default

  PATH_HELPERS = %i[
    media_banks_url media_banks_path
    media_bank_url media_bank_path
    articles_url articles_path
    article_url article_path
    studio_guides_url studio_guides_path
    studio_guide_url studio_guide_path
    chapter_studio_guide_url chapter_studio_guide_path
    chapter_rule_studio_guide_url chapter_rule_studio_guide_path
    posts_url posts_path
    post_url post_path
    new_post_url new_post_path
    canvas_post_url canvas_post_path
    render_post_url render_post_path
    post_transition_url post_transition_path
    post_render_url post_render_path
    preset_url preset_path
    sticker_preset_url sticker_preset_path
  ].freeze

  QUERY_ONLY_HELPERS = %i[
    internal_url internal_path
    admin_url admin_path
    transcript_url transcript_path
    storybook_url storybook_path
    storybook_page_url storybook_page_path
  ].freeze

  (PATH_HELPERS + QUERY_ONLY_HELPERS).each do |helper|
    define_method(helper) do |*args, **kwargs, &block|
      drop_path_vertical = PATH_HELPERS.include?(helper)
      args, kwargs = inject_studio_vertical(args, kwargs, drop_path_vertical:)
      super(*args, **kwargs, &block)
    end
  end

  private

    def inject_studio_vertical(args, kwargs, drop_path_vertical:)
      return [ args, kwargs ] if kwargs.key?(:vertical)

      if drop_path_vertical && vertical_arg?(args.first)
        kwargs = kwargs.merge(vertical: args.first.to_param)
        args = args.drop(1)
      else
        kwargs = kwargs.merge(vertical: studio_v.slug)
      end

      [ args, kwargs ]
    end

    def vertical_arg?(value)
      value.is_a?(Vertical) || (value.is_a?(String) && Vertical::SLUGS.include?(value))
    end
end

class ActionDispatch::IntegrationTest
  include StudioRoutesTestHelper
end
