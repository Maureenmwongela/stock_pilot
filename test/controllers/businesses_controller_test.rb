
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

  test "should get edit for own business" do
    business = businesses(:one)

    get edit_business_path(business)

    assert_response :success
    assert_select "h1", "Edit Business Details"
  end

  test "should update business details including currency" do
    business = businesses(:one)

    patch business_path(business), params: {
      business: {
        name: "Updated Business",
        business_type: "Wholesale",
        currency: "USD",
        phone: "0798765432",
        email: "updated@example.com",
        address: "Mombasa"
      }
    }

    business.reload

    assert_equal "Updated Business", business.name
    assert_equal "Wholesale", business.business_type
    assert_equal "USD", business.currency
    assert_equal "0798765432", business.phone
    assert_equal "updated@example.com", business.email
    assert_equal "Mombasa", business.address

    assert_redirected_to business_dashboard_path(business)
  end
  test "should update business automation preferences" do
    business = businesses(:one)

    patch business_path(business), params: {
      business: {
        low_stock_alerts_enabled: false,
        customer_payment_reminders_enabled: false,
        supplier_payment_reminders_enabled: false,
        overdue_summaries_enabled: false,
        daily_summaries_enabled: false
      }
    }

    business.reload

    assert_not business.low_stock_alerts_enabled?
    assert_not business.customer_payment_reminders_enabled?
    assert_not business.supplier_payment_reminders_enabled?
    assert_not business.overdue_summaries_enabled?
    assert_not business.daily_summaries_enabled?

    assert_redirected_to business_dashboard_path(business)
  end
  test "should reject invalid business updates" do
    business = businesses(:one)

    patch business_path(business), params: {
      business: {
        name: "",
        currency: "USD"
      }
    }

    assert_response :unprocessable_content
    assert_not business.reload.name.blank?
  end

  test "should not allow editing another user's business" do
    business = businesses(:two)

    get edit_business_path(business)

    assert_response :not_found

    patch business_path(business), params: {
      business: {
        name: "Unauthorized Change"
      }
    }

    assert_response :not_found
    assert_not_equal "Unauthorized Change", business.reload.name
  end
end
