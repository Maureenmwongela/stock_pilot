
require "test_helper"

class BusinessDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should show actual inventory statistics" do
    sign_in(users(:one))
    get business_dashboard_path(businesses(:one))

    assert_response :success
    assert_select ".sp-stat-number", text: "1", count: 2
    assert_select "p", text: "Products registered"
    assert_select "p", text: "Products needing restocking"
  end

  test "should not access another user's dashboard" do
    sign_in(users(:one))
    get business_dashboard_path(businesses(:two))

    assert_response :not_found
  end
end
