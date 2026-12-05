# frozen_string_literal: true

require "test_helper"

class GenerateBusinessAuditTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @user = users(:lazaro_nixon)
    @audit = business_audits(:lazaro_intake)
    @audit.update!(
      status: :generating,
      inputs_ready_at: Time.current,
      generating_started_at: Time.current,
      wishes: "More Saturday walk-ins"
    )
    @user.update!(business_name: "Lazaro Cuts", address: "1 High St")

    attach_photo!(
      @user.library_media.create!(kind: "photo", folder: folders(:exterior)),
      "shop-front.jpg"
    )
    attach_photo!(
      @user.library_media.create!(kind: "photo", folder: folders(:interior)),
      "shop-inside.jpg"
    )
    attach_photo!(
      @user.library_media.create!(kind: "photo", folder: folders(:customer)),
      "cut.jpg"
    )
    attach_photo!(
      LibraryMedia.create!(kind: "photo", folder: folders(:bank_barbershops), user: nil, source_url: "bank://fixture-1"),
      "bank.jpg"
    )
  end

  test "selects one rule per chapter, attaches befores, enqueues afters, reaches review" do
    chapters = guides(:barbershop).chapters.includes(:rules)
    chat = rule_chat(chapters.map { |chapter| { "chapter_id" => chapter.id, "rule_id" => chapter.rules.first.id } })

    assert_enqueued_jobs chapters.size, only: GenerateBusinessAuditAfterJob do
      GenerateBusinessAudit.call(
        @audit,
        rule_selector: ->(audit) { SelectBusinessAuditRules.call(audit, chat:) }
      )
    end

    @audit.reload
    assert_predicate @audit, :review?
    assert_nil @audit.generation_error
    assert_equal chapters.size, @audit.audit_rules.count

    chapters.each do |chapter|
      rule = @audit.audit_rules.joins(:guide_rule).find_by!(guide_rules: { guide_chapter_id: chapter.id })
      assert rule.before_ready?
      assert_equal 1, rule.examples.count
      assert_not_nil rule.examples.first.before_media_id
    end
  end

  test "records generation_error and stays generating on failure" do
    chat = Object.new
    chat.define_singleton_method(:ask) { |*_args, **_kwargs| raise RubyLLM::Error, "boom" }

    error = assert_raises(GenerateBusinessAudit::Error) do
      GenerateBusinessAudit.call(
        @audit,
        rule_selector: ->(audit) { SelectBusinessAuditRules.call(audit, chat:) }
      )
    end

    assert_match(/boom/, error.message)
    @audit.reload
    assert_predicate @audit, :generating?
    assert_match(/boom/, @audit.generation_error)
    assert_equal 0, @audit.audit_rules.count
  end

  test "falls back to first chapter rule when model picks an invalid id" do
    chapters = guides(:barbershop).chapters.includes(:rules)
    chat = rule_chat(chapters.map { |chapter| { "chapter_id" => chapter.id, "rule_id" => 0 } })

    GenerateBusinessAudit.call(
      @audit,
      rule_selector: ->(audit) { SelectBusinessAuditRules.call(audit, chat:) }
    )

    @audit.reload
    assert_predicate @audit, :review?
    chapters.each do |chapter|
      selected = @audit.audit_rules.joins(:guide_rule).find_by!(guide_rules: { guide_chapter_id: chapter.id })
      assert_equal chapter.rules.min_by(&:position).id, selected.guide_rule_id
    end
  end

  test "job performs pipeline with stubbed rule selection" do
    chapters = guides(:barbershop).chapters.includes(:rules)
    chat = rule_chat(chapters.map { |chapter| { "chapter_id" => chapter.id, "rule_id" => chapter.rules.first.id } })
    original = GenerateBusinessAudit.method(:call)
    GenerateBusinessAudit.define_singleton_method(:call) do |audit, **_opts|
      original.call(audit, rule_selector: ->(a) { SelectBusinessAuditRules.call(a, chat:) })
    end

    GenerateBusinessAuditJob.perform_now(@audit.id)

    assert_predicate @audit.reload, :review?
  ensure
    GenerateBusinessAudit.define_singleton_method(:call, original) if original
  end

  private

    def attach_photo!(media, filename)
      media.file.attach(io: file_fixture("logo.png").open, filename:, content_type: "image/png")
      media
    end

    def rule_chat(selections)
      reply = Struct.new(:parsed, :content).new({ "selections" => selections }, nil)
      chat = Object.new
      chat.define_singleton_method(:ask) { |*_args, **_kwargs| reply }
      chat
    end
end
