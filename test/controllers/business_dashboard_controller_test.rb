require "test_helper"

class BusinessDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    sign_in(users(:one))
    get business_dashboard_path(businesses(:one))

    assert_response :success
  end
end