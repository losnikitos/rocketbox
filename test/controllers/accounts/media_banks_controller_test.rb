# frozen_string_literal: true

require "test_helper"

class Accounts::MediaBanksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = sign_in_as(users(:admin_user))
    @shop = Tag.find_or_create_by!(name: "01-demo-shop")
    @exterior = Tag.find_or_create_by!(name: "exterior")
    @media = LibraryMedia.create!(kind: "photo", folder: folders(:bank), tags: [ @shop, @exterior ])
    @media.file.attach(io: StringIO.new("fakejpg"), filename: "shop.jpg", content_type: "image/jpeg")
  end

  test "index groups by business and filters by tag" do
    get media_banks_url(account: @admin.id)
    assert_response :success
    assert_select "section#demo-shop h2 a[href=?]", "#demo-shop", text: /Demo Shop/
    assert_select "section#demo-shop ##{dom_id(@media)}"
    assert_select "a[href=?]", media_bank_path(@media, account: @admin.id)
    assert_select "a[href=?]", media_banks_path(tag_id: @exterior.id, account: @admin.id), text: /#exterior/
    assert_select "[popover]", count: 0
    assert_select "[data-controller=gallery-lightbox]", count: 0

    get media_banks_url(tag_id: @exterior.id, account: @admin.id)
    assert_response :success
    assert_select "a[href=?]", media_bank_path(@media, account: @admin.id)
  end

  test "show is a dedicated page with editable tags and delete via Del" do
    get media_bank_url(@media, account: @admin.id)
    assert_response :success
    assert_select "aside form[onchange*=requestSubmit] button[aria-label=Tags]"
    assert_select "p", text: /Copy this page URL/, count: 0
    assert_select "[data-gallery-lightbox-target=panel]", count: 0
    assert_select "button[popovertarget]", count: 0
    assert_select "form#media-bank-delete[data-gallery-lightbox-target=delete] input[name=continue][value='1']"
    assert_select "button[type=submit][form=media-bank-delete]", text: /Delete/
  end

  test "index hides the upload panel and keeps the header upload control" do
    get media_banks_url(account: @admin.id)
    assert_response :success
    assert_select "form.hidden[action=?]", media_banks_path(account: @admin.id)
    assert_select "label[for=media-bank-upload]", text: /Upload/
    assert_select "p", text: /Upload images/, count: 0
  end

  test "upload create, update tags, and destroy" do
    assert_difference -> { LibraryMedia.bank.count }, 1 do
      post media_banks_url(account: @admin.id), params: {
        files: [ fixture_file_upload("logo.png", "image/png") ]
      }
    end
    created = LibraryMedia.bank.order(:id).last
    assert_redirected_to media_bank_path(created, account: @admin.id)
    assert_empty created.tags

    patch media_bank_url(created, account: @admin.id),
          params: { library_media: { tag_ids: [ "", @shop.id, @exterior.id ] } }
    assert_response :no_content
    assert_equal [ @shop, @exterior ].sort_by(&:id), created.reload.tags.order(:id).to_a

    patch media_bank_url(created, account: @admin.id),
          params: { library_media: { tag_ids: [ "" ] } }
    assert_response :no_content
    assert_empty created.reload.tags

    assert_difference -> { LibraryMedia.bank.count }, -1 do
      delete media_bank_url(created, account: @admin.id)
    end
    assert_redirected_to media_banks_path(account: @admin.id)
  end

  test "destroy from index responds with turbo stream without redirect" do
    other = LibraryMedia.create!(kind: "photo", folder: folders(:bank), tags: [ @shop, @exterior ])
    other.file.attach(io: StringIO.new("fakejpg"), filename: "other.jpg", content_type: "image/jpeg")

    assert_difference -> { LibraryMedia.bank.count }, -1 do
      delete media_bank_url(@media, account: @admin.id),
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
    assert_equal Mime[:turbo_stream].to_s, response.media_type
    assert_includes response.body, %(target="#{dom_id(@media)}")
    assert_includes response.body, %(target="demo-shop-count")
    assert_includes response.body, "(1)"
  ensure
    other&.destroy
  end

  test "destroy from index removes empty shop section via turbo stream" do
    assert_difference -> { LibraryMedia.bank.count }, -1 do
      delete media_bank_url(@media, account: @admin.id),
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
    assert_includes response.body, %(target="#{dom_id(@media)}")
    assert_includes response.body, %(target="demo-shop")
    assert_not_includes response.body, "demo-shop-count"
  end

  test "destroy from show continues to the next neighbour" do
    @media.update!(created_at: 1.day.ago)
    older = LibraryMedia.create!(kind: "photo", folder: folders(:bank), created_at: 2.days.ago)
    older.file.attach(io: StringIO.new("fakejpg"), filename: "older.jpg", content_type: "image/jpeg")
    newer = LibraryMedia.create!(kind: "photo", folder: folders(:bank), created_at: 1.hour.ago)
    newer.file.attach(io: StringIO.new("fakejpg"), filename: "newer.jpg", content_type: "image/jpeg")
    # Order is created_at desc: newer, @media, older — deleting @media continues to older (next).
    assert_difference -> { LibraryMedia.bank.count }, -1 do
      delete media_bank_url(@media, account: @admin.id), params: { continue: "1" }
    end
    assert_redirected_to media_bank_path(older, account: @admin.id)
  ensure
    older&.destroy
    newer&.destroy
  end

  test "destroy from show with no neighbours returns to index" do
    LibraryMedia.bank.where.not(id: @media.id).find_each(&:destroy!)
    assert_difference -> { LibraryMedia.bank.count }, -1 do
      delete media_bank_url(@media, account: @admin.id), params: { continue: "1" }
    end
    assert_redirected_to media_banks_path(account: @admin.id)
  end

  test "studio nav points at media bank" do
    get media_banks_url(account: @admin.id)
    assert_select "a[href=?][aria-selected=true]", media_banks_path(account: @admin.id), text: /Media bank/
    assert_select "a[href=?]", posts_path(account: @admin.id)
  end

  test "non-admin is blocked" do
    sign_in_as(users(:lazaro_nixon))
    get media_banks_url
    assert_redirected_to root_path
  end
end
