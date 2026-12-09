require "test_helper"

class BusinessesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in(users(:one))
  end

  test "should get new" do
    get new_business_path
    assert_response :success
  end

  test "should create business" do
    assert_difference("Business.count", 1) do
      post businesses_path, params: {
        business: {
          name: "Test Business",
          business_type: "Retail",
          phone: "0712345678",
          email: "business@example.com",
          address: "Nairobi"
        }
      }
    end

    assert_response :redirect
  end
end