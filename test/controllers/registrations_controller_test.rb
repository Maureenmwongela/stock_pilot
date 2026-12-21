
require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "should get registration page" do
    get register_path

    assert_response :success
  end

  test "should create user and require email verification" do
    assert_difference("User.count", 1) do
      assert_difference("OtpChallenge.count", 1) do
        post register_path, params: {
          user: {
            name: "New Test User",
            email: "newuser@example.com",
            password: "password123",
            password_confirmation: "password123"
          }
        }
      end
    end

    user = User.find_by(email: "newuser@example.com")

    assert_redirected_to new_email_verification_path
    assert_equal user.id, session[:pending_user_id]
    assert_nil session[:user_id]
    assert_not user.email_verified?
  end

  test "should reject passwords shorter than 8 characters" do
    assert_no_difference("User.count") do
      post register_path, params: {
        user: {
          name: "Short Password User",
          email: "short@example.com",
          password: "short",
          password_confirmation: "short"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should reject duplicate email addresses regardless of case" do
    existing_user = users(:one)

    assert_no_difference("User.count") do
      post register_path, params: {
        user: {
          name: "Duplicate User",
          email: existing_user.email.upcase,
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should reject mismatched password confirmation" do
    assert_no_difference("User.count") do
      post register_path, params: {
        user: {
          name: "Mismatch User",
          email: "mismatch@example.com",
          password: "password123",
          password_confirmation: "different123"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should reject invalid email addresses" do
    assert_no_difference("User.count") do
      post register_path, params: {
        user: {
          name: "Invalid Email User",
          email: "not-an-email",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_response :unprocessable_content
  end
end
