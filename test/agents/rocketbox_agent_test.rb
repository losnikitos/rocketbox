# frozen_string_literal: true

require "test_helper"

class RocketboxAgentTest < ActiveSupport::TestCase
  test "audit brief shows product, email gate, and missing fields" do
    user = users(:lazaro_nixon)
    user.update!(
      product_intent: Product::AUDIT,
      business_name: "Wick Lane Barbershop",
      email: nil, homepage_url: nil, business_description: nil,
      whatsapp_phone: "15551234567"
    )
    BusinessAudit.ensure_for!(user)

    brief = RocketboxAgent.business_brief(user)

    assert_includes brief, "Audit intake: INCOMPLETE"
    assert_includes brief, "Product: audit"
    assert_includes brief, "Business name: Wick Lane Barbershop"
    assert_includes brief, "Email: (missing)"
    assert_includes brief, "WhatsApp: connected"
  end

  test "audit brief is ready to submit with email and whatsapp phone" do
    user = users(:lazaro_nixon)
    user.update!(
      product_intent: Product::AUDIT,
      email: "shop@example.com",
      whatsapp_phone: "15551234567",
      business_name: "Acme"
    )
    BusinessAudit.ensure_for!(user)

    assert_includes RocketboxAgent.business_brief(user), "Audit intake: READY_TO_SUBMIT"
  end

  test "audit brief is submitted after awaiting_admin" do
    user = users(:lazaro_nixon)
    user.update!(product_intent: Product::AUDIT, email: "shop@example.com", whatsapp_phone: "15551234567")
    audit = BusinessAudit.ensure_for!(user)
    audit.submit!

    assert_includes RocketboxAgent.business_brief(user), "Audit intake: SUBMITTED"
  end

  test "smm brief stays incomplete without instagram" do
    user = users(:lazaro_nixon)
    user.update!(
      product_intent: Product::SMM,
      business_name: "Acme", phone: "1", name: "Ada", address: "1 High St",
      homepage_url: "https://acme.test", business_description: "Cuts", business_hours: "9-5",
      whatsapp_phone: "15551234567"
    )
    logo = user.library_media.create!(kind: "photo", folder: Folder.logo)
    logo.file.attach(io: StringIO.new("logo"), filename: "logo.png", content_type: "image/png")

    brief = RocketboxAgent.business_brief(user)

    assert_includes brief, "Onboarding: INCOMPLETE"
    assert_includes brief, "WhatsApp: connected"
    assert_includes brief, "Instagram: (missing)"
  end

  test "smm brief is complete when every field and the logo are set" do
    user = users(:lazaro_nixon)
    user.update!(
      product_intent: Product::SMM,
      business_name: "Acme", phone: "1", name: "Ada", address: "1 High St",
      homepage_url: "https://acme.test", business_description: "Cuts", business_hours: "9-5",
      whatsapp_phone: "15551234567", instagram_user_id: "ig", instagram_access_token: "token"
    )
    logo = user.library_media.create!(kind: "photo", folder: Folder.logo)
    logo.file.attach(io: StringIO.new("logo"), filename: "logo.png", content_type: "image/png")

    assert_includes RocketboxAgent.business_brief(user), "Onboarding: COMPLETE"
  end

  test "system messages use audit instructions by default" do
    user = users(:lazaro_nixon)
    user.update!(
      product_intent: Product::AUDIT,
      business_name: "Wick Lane Barbershop",
      email: nil, homepage_url: nil, business_description: nil
    )
    BusinessAudit.ensure_for!(user)

    messages = RocketboxAgent.system_messages(user)

    assert_equal 2, messages.size
    assert_includes messages[0], "business audit"
    assert_includes messages[0], "prioritize Email"
    assert_includes messages[1], "Audit intake: INCOMPLETE"
    assert_includes messages[1], "Business name: Wick Lane Barbershop"
  end

  test "reply forgets a chat-only message and replays an incoming one" do
    user = users(:lazaro_nixon)
    user.update!(product_intent: Product::AUDIT, email: nil, homepage_url: nil, business_description: nil)
    BusinessAudit.ensure_for!(user)
    chat = user.create_chat!
    chat.messages.create!(role: "user", content: "secret previous turn")
    IncomingMessage.create!(channel: "whatsapp", user:, kind: "text", body: "hello from them", payload: { "id" => "wamid.hello" })
    seen = []
    original = Chat.instance_method(:complete)
    Chat.define_method(:complete) do |*|
      seen << to_llm.messages.map { |m| "#{m.role} #{m.content}" }.join("\n")
      Struct.new(:content).new("What is your email?")
    end
    # find builds the xAI chat before complete runs. CI has no key; the stub never calls the API.
    previous_key = RubyLLM.config.xai_api_key
    RubyLLM.config.xai_api_key = "test"

    assert_no_difference -> { Chat.where(user:).count } do
      RocketboxAgent.reply(user, "second")
    end

    assert_equal 1, seen.size
    assert_includes seen[0], "Audit intake: INCOMPLETE"
    assert_includes seen[0], "hello from them"
    assert_includes seen[0], "second"
    assert_not_includes seen[0], "secret previous turn"
  ensure
    RubyLLM.config.xai_api_key = previous_key if defined?(previous_key)
    Chat.define_method(:complete, original) if original
  end
end
