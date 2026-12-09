
require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_path

    assert_response :success
  end

  test "should show only the logged-in user's businesses" do
    sign_in(users(:one))

    get root_path

    assert_response :success
    assert_select "h3", text: businesses(:one).name
    assert_select "h3", text: businesses(:two).name, count: 0
  end

  test "visitors should not see private business records" do
    get root_path

    assert_response :success
    assert_select "h3", text: businesses(:one).name, count: 0
    assert_select "h3", text: businesses(:two).name, count: 0
  end
end
