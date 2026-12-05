# frozen_string_literal: true

require "test_helper"

class GenerateBusinessAuditAfterTest < ActiveSupport::TestCase
  setup do
    @user = users(:lazaro_nixon)
    @audit = business_audits(:lazaro_intake)
    @audit.update!(status: :review)
    @rule = @audit.audit_rules.create!(guide_rule: guide_rules(:facade), position: 1)
    before = @user.library_media.create!(kind: "photo", folder: folders(:exterior))
    before.file.attach(io: file_fixture("logo.png").open, filename: "before.jpg", content_type: "image/png")
    @example = @rule.examples.create!(before_media: before, position: 1)
    @original_paint = RubyLLM.method(:paint)
  end

  teardown do
    RubyLLM.define_singleton_method(:paint, @original_paint)
  end

  test "attaches after image from paint" do
    RubyLLM.define_singleton_method(:paint) do |*_args, **_kwargs|
      RubyLLM::Image.new(data: Base64.strict_encode64("after-bytes"), usage: { "cost" => 0.01 })
    end

    GenerateBusinessAuditAfter.call(@example)

    assert @example.reload.after_ready?
    assert_equal "after-bytes", @example.after_image.download
    assert_nil @example.after_error
  end

  test "job isolates failure on the example" do
    RubyLLM.define_singleton_method(:paint) { |*_args, **_kwargs| raise RubyLLM::Error, "paint failed" }

    GenerateBusinessAuditAfterJob.perform_now(@example.id)

    @example.reload
    assert_not @example.after_ready?
    assert_match(/paint failed/, @example.after_error)
    assert_predicate @audit.reload, :review?
  end
end
