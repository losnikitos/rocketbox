# frozen_string_literal: true

require "test_helper"

class PostStickerTest < ActiveSupport::TestCase
  test "ensure_seeded attaches png for guide-promo stickers" do
    sticker = PostSticker.ensure_seeded!(
      preset_slug: "guide-promo",
      slug: "confused",
      name: "Confused",
      position: 1,
      filename: "confused.png"
    )

    assert sticker.persisted?
    assert sticker.image.attached?
    assert_equal "image/png", sticker.image.content_type
    assert_equal sticker, PostSticker.for_preset("guide-promo").find_by!(slug: "confused")
  end

  test "rejects unknown preset" do
    sticker = PostSticker.new(preset_slug: "nope", slug: "x", name: "X", position: 0)
    sticker.image.attach(io: File.open(Rails.root.join("test/fixtures/files/logo.png")), filename: "logo.png", content_type: "image/png")
    assert_not sticker.valid?
    assert_includes sticker.errors[:preset_slug], "is not a known preset"
  end
end
