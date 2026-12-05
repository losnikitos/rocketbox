# frozen_string_literal: true

# One image-model call for a BusinessAuditExample: same-scene transform from before + rule prompt.
class GenerateBusinessAuditAfter
  Error = Class.new(StandardError)

  SAME_SCENE = "Same-scene transform: keep camera angle, composition, lighting, and location fixed. " \
    "Apply only the change described. Do not switch to a different shop or angle."

  def self.call(example) = new(example).call

  def initialize(example)
    @example = example
  end

  def call
    raise Error, "Before media missing" unless @example.before_ready?

    rule = @example.guide_rule
    prompt = [ SAME_SCENE, rule.prompt.presence || rule.title, rule.body.to_s.truncate(400) ]
      .compact_blank
      .join("\n\n")

    result = RubyLLM.paint(prompt, with: @example.before_media.file.blob)
    @example.after_image.attach(
      io: StringIO.new(result.to_blob),
      filename: "audit-#{@example.business_audit.id}-rule-#{rule.number}-after.jpg",
      content_type: "image/jpeg"
    )
    @example.update!(after_error: nil)
    @example
  end
end
