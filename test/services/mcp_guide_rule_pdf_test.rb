# frozen_string_literal: true

require "test_helper"

class McpGuideRulePdfTest < ActiveSupport::TestCase
  setup do
    @rule = guide_rules(:facade)
    @admin = users(:admin_user)
    @context = Data.define(:auth_info).new(Data.define(:subject).new(@admin.id))
  end

  test "update_guide_rule attaches a PDF and purge_pdf removes it" do
    attached = McpTools::GuideRules::Update.call(
      id: @rule.id,
      pdf: data_uri(pdf_bytes),
      pdf_filename: "Before the first client.pdf",
      server_context: @context
    )

    body = json(attached)
    assert_equal false, attached.error?
    assert_equal "Before the first client.pdf", body["pdf_filename"]
    assert_match %r{/rails/active_storage/}, body["pdf_url"]
    assert @rule.reload.pdf.attached?

    listed = json(McpTools::GuideRules::Get.call(id: @rule.id, server_context: @context))
    assert_equal "Before the first client.pdf", listed["pdf_filename"]

    purged = McpTools::GuideRules::Update.call(id: @rule.id, purge_pdf: true, server_context: @context)
    assert_equal false, purged.error?
    assert_nil json(purged)["pdf_url"]
    assert_not @rule.reload.pdf.attached?
  end

  test "update_guide_rule rejects a file that is not a PDF" do
    response = McpTools::GuideRules::Update.call(
      id: @rule.id,
      pdf: data_uri("hello"),
      server_context: @context
    )

    assert_predicate response, :error?
    assert_match(/must be a PDF/, json(response)["error"])
    assert_not @rule.reload.pdf.attached?
  end

  private

    def json(response)
      JSON.parse(response.content.first[:text])
    end

    def data_uri(bytes)
      "data:application/pdf;base64,#{Base64.strict_encode64(bytes)}"
    end

    def pdf_bytes
      <<~PDF.b
        %PDF-1.4
        1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj
        2 0 obj << /Type /Pages /Count 1 /Kids [3 0 R] >> endobj
        3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 200 200] >> endobj
        trailer << /Root 1 0 R >>
        %%EOF
      PDF
    end
end
