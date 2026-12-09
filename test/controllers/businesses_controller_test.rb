
require "test_helper"

class BusinessesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in(users(:one))
  end

  test "should get new" do
    get new_business_path

    assert_response :success
  end

  test "should create business belonging to the logged-in user" do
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

    business = Business.find_by!(name: "Test Business")

    assert_equal users(:one).id, business.user_id
    assert_redirected_to root_path
  end

  test "should not create business with invalid details" do
    assert_no_difference("Business.count") do
      post businesses_path, params: {
        business: {
          name: "",
          business_type: "Retail"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not allow assigning a business to another user" do
    post businesses_path, params: {
      business: {
        name: "Secure Business",
        business_type: "Retail",
        user_id: users(:two).id
      }
    }

    business = Business.find_by!(name: "Secure Business")

    assert_equal users(:one).id, business.user_id
  end

  test "should redirect visitors from the new business page" do
    delete logout_path

    get new_business_path

    assert_redirected_to login_path
  end

  test "should not allow visitors to create a business" do
    delete logout_path

    assert_no_difference("Business.count") do
      post businesses_path, params: {
        business: {
          name: "Unauthorized Business",
          business_type: "Retail"
        }
      }
    end

    assert_redirected_to login_path
  end

end
