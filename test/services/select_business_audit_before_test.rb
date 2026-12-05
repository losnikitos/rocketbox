# frozen_string_literal: true

require "test_helper"

class SelectBusinessAuditBeforeTest < ActiveSupport::TestCase
  setup do
    @user = users(:lazaro_nixon)
    @audit = business_audits(:lazaro_intake)
    @audit.update!(status: :generating)
    @audit_rule = @audit.audit_rules.create!(guide_rule: guide_rules(:facade), position: 1)
  end

  test "prefers user exterior photo for facade rule" do
    exterior = attach!(@user.library_media.create!(kind: "photo", folder: folders(:exterior)), "ext.jpg")
    attach!(@user.library_media.create!(kind: "photo", folder: folders(:interior)), "int.jpg")

    picked = SelectBusinessAuditBefore.call(@audit_rule)

    assert_equal exterior, picked
  end

  test "falls back to media bank when user has no matching photos" do
    bank = attach!(
      LibraryMedia.create!(kind: "photo", folder: folders(:bank_barbershops), user: nil, source_url: "bank://before-test"),
      "bank.jpg"
    )

    picked = SelectBusinessAuditBefore.call(@audit_rule)

    assert_equal bank, picked
  end

  test "skips already used media ids" do
    first = attach!(@user.library_media.create!(kind: "photo", folder: folders(:exterior)), "a.jpg")
    second = attach!(@user.library_media.create!(kind: "photo", folder: folders(:exterior)), "b.jpg")

    picked = SelectBusinessAuditBefore.call(@audit_rule, used_media_ids: [ first.id ])

    assert_equal second, picked
  end

  test "raises when nothing is available" do
    error = assert_raises(SelectBusinessAuditBefore::Error) do
      SelectBusinessAuditBefore.call(@audit_rule)
    end

    assert_match(/No before photo/, error.message)
  end

  private

    def attach!(media, filename)
      media.file.attach(io: file_fixture("logo.png").open, filename:, content_type: "image/png")
      media
    end
end
