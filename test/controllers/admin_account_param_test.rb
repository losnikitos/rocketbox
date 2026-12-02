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

  test "Studio lives under /studio/:vertical without account in the path" do
    sign_in_as(users(:admin_user))
    customer = users(:lazaro_nixon)
    v = Vertical.default
    Post.ensure_defaults!(v.slug)
    post_row = Post.for_vertical(v.slug).find_by!(preset_slug: "guide-promo")

    get posts_url(v)
    assert_response :success
    assert_match %r{\A/studio/#{v.slug}/}, path
    assert_nil request.params[:account]
    assert_select "nav[aria-label='Primary'] a[href=?]", posts_path(v)
    assert_select "nav[aria-label='Primary'] a[href=?]", media_banks_path(v)
    assert_select "nav[aria-label='Primary'] a[href=?]", articles_path(v)
    assert_select "nav[aria-label='Primary'] a[href=?]", studio_guides_path(v)
    assert_select "nav[aria-label='Primary'] a[href=?]", preset_path(v, "guide-promo")

    get posts_url(v, account: customer.id)
    assert_response :success
    assert_match %r{\A/studio/#{v.slug}/posts}, path

    get media_banks_url(v, tag_id: 1)
    assert_response :success

    get articles_url(v)
    assert_response :success

    get studio_guides_url(v)
    assert_response :success

    get preset_url(v, "guide-promo")
    assert_response :success

    get post_url(v, post_row, view: "preview")
    assert_response :success
  end

  test "Studio vertical switcher links to the other path hub without ?vertical=" do
    sign_in_as(users(:admin_user))
    schools = Vertical.find("language-schools")
    shops = Vertical.find("barbershops")

    get studio_vertical_url(schools)
    assert_response :success
    assert_select "nav[aria-label='Primary'] a[href=?]", studio_vertical_path(shops), text: /Switch to #{shops.name}/
    assert_select "nav[aria-label='Primary'] a[href=?]", "/studio?vertical=#{schools.slug}", count: 0
    assert_select "a[href=?]", studio_vertical_path(shops), text: "Switch to #{shops.name}"

    get studio_vertical_url(shops)
    assert_response :success
    assert_select "nav[aria-label='Primary'] a[href=?]", studio_vertical_path(schools), text: /Switch to #{schools.name}/
    assert_select "nav[aria-label='Primary'] a[href=?]", "/studio?vertical=#{shops.slug}", count: 0
  end
end
