require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "should get registration page" do
    get register_path
    assert_response :success
  end

  test "should create user" do
    assert_difference("User.count", 1) do
      post register_path, params: {
        user: {
          name: "New Test User",
          email: "newuser@example.com",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_response :redirect
  end
end