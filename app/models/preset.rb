# frozen_string_literal: true

# Coded promo preset (Rocketbox advertising itself — not customer SMM workflows).
# Subclasses define CTA, scene formula and other hard-coded bits; Posts hold settings.
# No index/show UI — referenced by slug.
class Preset
  SIZE = [ 1080, 1920 ].freeze

  # `confused`: a still that plays the confused sticker (it is followed by an overlay).
  Scene = Data.define(:slug, :kind, :label, :image, :from, :to, :text, :href, :video, :confused) do
    def initialize(confused: false, **) = super
    def still? = kind == :still
    def overlay? = kind == :overlay
    def transition? = kind == :transition
    def cta? = kind == :cta
    def renderable? = still? || overlay? || cta?
    def uploaded_video? = transition? && video&.video?
  end

  Overlay = Data.define(:number, :text)

  def self.all = [ GuidePromo.new ]

  def self.find(slug) = all.find { it.slug == slug } || raise(ActiveRecord::RecordNotFound)

  def size = SIZE

  def to_param = slug

  def overlay_text(number)
    overlays.find { it.number == number.to_i }&.text.to_s
  end

  def find_scene(slug, post:)
    scenes_for(post).find { it.slug == slug } || raise(ActiveRecord::RecordNotFound)
  end

  def template_for(scene) = "accounts/presets/scenes/#{scene.kind}"

  # Embedded image for standalone exports; blob URL for Studio and the render canvas.
  def background_for(scene, data_url: false)
    ref = scene.image || scene.from
    return unless ref

    data_url ? self.class.image_data_url(ref) : self.class.preview_url(ref)
  end

  def stickers = PostSticker.for_preset(slug)

  def sticker(key) = stickers.find_by(slug: key.to_s)

  def sticker_src(key, data_url: false)
    record = sticker(key)
    return unless record&.image&.attached?

    data_url ? self.class.attachment_data_url(record.image) : self.class.attachment_preview_url(record.image)
  end

  # Seconds to hold / play a renderable scene in Preview and the MP4.
  def hold_seconds(scene)
    return overlay_duration if scene.overlay?
    return cta_hold_seconds if scene.cta?

    still_hold_seconds
  end

  # Still frames (v0, v1, …) on the continuous Preview timeline / MP4.
  def still_hold_seconds = 1.0

  # CTA stays longer than stills so the end card can be read.
  def cta_hold_seconds = 2.0

  # Idea + card. Confused plays on the still before it. Subclasses may override.
  def overlay_duration = 2.0

  # Cross-fade length when a transition scene has no uploaded video (matches PostRenderJob::FADE).
  def transition_fade_seconds = 0.5

  # Continuous Preview timeline: every filmstrip scene is a scrubbable segment.
  def preview_duration(scene)
    return hold_seconds(scene) unless scene.transition?

    if scene.uploaded_video?
      duration = scene.video.video.blob.metadata["duration"].to_f
      duration.positive? ? duration : 1.0
    else
      transition_fade_seconds
    end
  end

  def animated?(scene) = scene.overlay? || scene.confused

  # Hard cut into overlays — fly-in replaces the old cross-fade on the rule card.
  def hard_cut_before?(scene) = scene.overlay?

  def self.preview_url(ref)
    return unless (attachment = resolve_attachment(ref))

    attachment_preview_url(attachment)
  end

  def self.image_data_url(ref)
    attachment = resolve_attachment(ref) or raise Errno::ENOENT, ref.inspect
    attachment_data_url(attachment)
  end

  def self.attachment_preview_url(attachment)
    Rails.application.routes.url_helpers.rails_blob_path(attachment, only_path: true)
  end

  def self.attachment_data_url(attachment)
    mime = attachment.content_type.presence || "image/png"
    "data:#{mime};base64,#{Base64.strict_encode64(attachment.download)}"
  end

  def self.resolve_attachment(ref)
    file = ref.try(:file)
    file if file&.attached?
  end

  def self.image_bytes(ref)
    attachment = resolve_attachment(ref) or raise Errno::ENOENT, ref.inspect
    [ attachment.download, attachment.content_type.presence || "image/jpeg" ]
  end

  def self.screenshot(url, size:) = Layer.screenshot_url(url, size:)

  def self.screenshot_timeline(url, size:, duration:, fps:) =
    Layer.screenshot_timeline(url, size:, duration:, fps:)

  def scenes_for(post) = raise NotImplementedError, "#{self.class}#scenes_for"
  def default_post_attrs = raise NotImplementedError, "#{self.class}#default_post_attrs"
  def overlays = raise NotImplementedError, "#{self.class}#overlays"
  def slug = raise NotImplementedError, "#{self.class}#slug"
  def name = raise NotImplementedError, "#{self.class}#name"
end
