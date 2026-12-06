# frozen_string_literal: true

require "test_helper"

class AdminAccountParamTest < ActionDispatch::IntegrationTest
  test "admin URLs always carry the viewed business" do
    admin = sign_in_as(users(:admin_user))
    customer = users(:lazaro_nixon)

    get library_folders_url("inbox")
    assert_redirected_to library_folders_url("inbox", account: admin.id)

    get app_url(account: customer.id)
    assert_redirected_to recent_url(account: customer.id)

    get business_url(account: customer.id)
    assert_response :success
    assert_select "select#account_user_id option[value=?]", admin.id.to_s
    assert_select "select#account_user_id option[selected][value=?]", customer.id.to_s
    assert_select "input[name='user[business_name]'][value=?]", customer.business_name
    assert_select "nav[aria-label='Primary'] a[href=?]", reviews_path(account: customer.id)

    get "/app/reviews?archived=1"
    assert_redirected_to reviews_url(archived: 1, account: customer.id)

    patch business_url(account: customer.id), params: {
      user: { business_name: "Switched Shop", business_hours: "Mon–Fri 9–5" }
    }
    assert_redirected_to business_url(account: customer.id)
    assert_equal "Switched Shop", customer.reload.business_name
    assert_equal "Rocketbox Admin", admin.reload.business_name

    get business_url(account: "nope")
    assert_redirected_to business_url(account: admin.id)
  end

  test "non-admin ignores the account param and sees their company, not a selector" do
    user = sign_in_as(users(:lazaro_nixon))

    get library_folders_url("inbox", account: users(:admin_user).id)
    assert_response :success
    assert_select "select#account_user_id", count: 0
    assert_select "[aria-label=Company][aria-readonly=true]", text: /#{user.business_name}/
    assert_select "nav[aria-label='Primary'] a[href=?]", reviews_path
  end

  test "Internal Studio lives under /internal with ?vertical= and without account" do
    sign_in_as(users(:admin_user))
    customer = users(:lazaro_nixon)
    v = Vertical.default
    Post.ensure_defaults!(v.slug)
    post_row = Post.for_vertical(v.slug).find_by!(preset_slug: "guide-promo")

    get posts_url(vertical: v)
    assert_response :success
    assert_match %r{\A/internal/posts}, path
    assert_equal v.slug, request.params[:vertical]
    assert_select "nav[aria-label='Workspace'] a[aria-current=page]", text: "Internal"
    assert_select "select#account_user_id", count: 0
    assert_select "select#internal_vertical"
    assert_select "nav[aria-label='Primary'] a[href=?]", posts_path(vertical: v)
    assert_select "nav[aria-label='Primary'] a[href=?]", media_banks_path(vertical: v)
    assert_select "nav[aria-label='Primary'] a[href=?]", articles_path(vertical: v)
    assert_select "nav[aria-label='Primary'] a[href=?]", studio_guides_path(vertical: v)
    assert_select "nav[aria-label='Primary'] a", text: "Guide promo", count: 0
    assert_select "nav[aria-label='Primary'] a[href='/jobs']", text: /Jobs/
    assert_select "nav[aria-label='Primary'] a[href='/admin']", text: /Active Admin/

    get posts_url(vertical: v, account: customer.id)
    assert_response :success
    assert_match %r{\A/internal/posts}, path
    assert_select "select#account_user_id", count: 0

    get media_banks_url(vertical: v, tag_id: 1)
    assert_response :success

    get articles_url(vertical: v)
    assert_response :success

    get studio_guides_url(vertical: v)
    assert_response :success

    get post_url(post_row, vertical: v, view: "preview")
    assert_response :success
  end

  test "Internal vertical switcher uses ?vertical= on the same path" do
    sign_in_as(users(:admin_user))
    schools = Vertical.find("language-schools")
    shops = Vertical.find("barbershops")

    get internal_url(vertical: schools)
    assert_response :success
    assert_select "select#internal_vertical option[selected][value=?]", schools.slug
    assert_select "nav[aria-label='Primary'] a[href=?]", media_banks_path(vertical: schools)

    get internal_url(vertical: shops)
    assert_response :success
    assert_select "select#internal_vertical option[selected][value=?]", shops.slug
    assert_select "nav[aria-label='Primary'] a[href=?]", media_banks_path(vertical: shops)
  end

  test "admin App sidebar puts Business before SMM Beta and links Internal first" do
    sign_in_as(users(:admin_user))

    get recent_url
    assert_redirected_to recent_url(account: users(:admin_user).id)

    get recent_url(account: users(:admin_user).id)
    assert_response :success
    assert_select "nav[aria-label='Workspace'] a[href=?]", internal_path(vertical: Vertical.default)
    assert_select "nav[aria-label='Workspace'] a[aria-current=page]", text: "App"
    assert_select "nav[aria-label='Primary'] summary", text: /Business/
    assert_select "nav[aria-label='Primary'] summary", text: /SMM/
    assert_select "nav[aria-label='Primary'] summary span", text: "Beta"
    assert_select "nav[aria-label='Primary'] summary", text: /Studio/, count: 0
  end
end
