
require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "should get login page" do
    get login_path
    assert_response :success
  end

  test "should log in user and establish a fresh session" do
    user = users(:one)

    post login_path, params: {
      email: user.email,
      password: "password123"
    }

    assert_redirected_to root_path
    assert_equal user.id, session[:user_id]
  end

  test "should normalize email when logging in" do
    user = users(:one)

    post login_path, params: {
      email: user.email.upcase,
      password: "password123"
    }

    assert_redirected_to root_path
    assert_equal user.id, session[:user_id]
  end
  test "should trim whitespace when logging in" do
    user = users(:one)

    post login_path, params: {
      email: "  #{user.email}  ",
      password: "password123"
    }

    assert_redirected_to root_path
    assert_equal user.id, session[:user_id]
  end


  test "should reject incorrect password" do
    post login_path, params: {
      email: users(:one).email,
      password: "wrongpassword"
    }

    assert_response :unprocessable_content
    assert_nil session[:user_id]
  end

  test "should reject unknown email" do
    post login_path, params: {
      email: "unknown@example.com",
      password: "password123"
    }

    assert_response :unprocessable_content
    assert_nil session[:user_id]
  end

  test "should log out user" do
    sign_in(users(:one))

    delete logout_path

    assert_redirected_to root_path
    assert_nil session[:user_id]
  end
end
