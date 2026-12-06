# frozen_string_literal: true

require "test_helper"

class McpToolsGuideChaptersTest < ActiveSupport::TestCase
  setup do
    @admin = users(:admin_user)
    @token = issue_token_for(@admin)
    @context = Struct.new(:auth_info).new(@token)
  end

  test "create update and list guide chapters" do
    McpTools::Verticals::Set.call(slug: "barbershops", server_context: @context)
    create = McpTools::GuideChapters::Create.call(
      title: "Lighting",
      guide_slug: "barbershop",
      lede: "How light hits the chair.",
      under_construction: true,
      server_context: @context
    )
    assert_not create.error?
    payload = JSON.parse(create.content.first[:text])
    assert_equal "Lighting", payload["title"]
    assert_equal true, payload["under_construction"]
    chapter_id = payload["id"]

    update = McpTools::GuideChapters::Update.call(
      id: chapter_id,
      title: "Lighting and shadows",
      under_construction: false,
      server_context: @context
    )
    assert_not update.error?
    updated = JSON.parse(update.content.first[:text])
    assert_equal "Lighting and shadows", updated["title"]
    assert_equal false, updated["under_construction"]

    list = McpTools::GuideChapters::List.call(guide_slug: "barbershop", server_context: @context)
    titles = JSON.parse(list.content.first[:text])["chapters"].map { it["title"] }
    assert_includes titles, "Lighting and shadows"
  end

  test "rejects missing auth" do
    response = McpTools::GuideChapters::List.call(
      guide_slug: "barbershop",
      server_context: Struct.new(:auth_info).new(nil)
    )
    assert response.error?
  end

  private

  def issue_token_for(user)
    app = McpOauthApplication.register!(
      redirect_uris: [ "http://127.0.0.1/callback" ],
      client_name: "Tool test",
      token_endpoint_auth_method: "none"
    )
    issued = McpAccessToken.issue!(
      application: app,
      user:,
      scopes: McpAuth.scopes_supported,
      resource: McpAuth.resource_url
    )
    McpTokenVerifier.new.verify(issued[:access_token])
  end
end
