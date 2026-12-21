
require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    users(:one).update!(email_verified_at: Time.current)
  end
  test "should get login page" do
    get login_path

    assert_response :success
  end



  test "should require email verification before signing in" do
    user = users(:one)
    user.update!(email_verified_at: nil)

    assert_difference("OtpChallenge.count", 1) do
      post login_path, params: {
        email: user.email,
        password: "password123"
      }
    end

    assert_redirected_to new_email_verification_path
    assert_equal user.id, session[:pending_user_id]
    assert_nil session[:user_id]
  end

  test "should require OTP verification on a new device" do
    user = users(:one)

    assert_difference("OtpChallenge.count", 1) do
      post login_path, params: {
        email: user.email,
        password: "password123"
      }
    end

    assert_redirected_to new_login_verification_path
    assert_equal user.id, session[:pending_login_user_id]
    assert_nil session[:user_id]
  end

  test "should log in directly from a trusted device" do
    user = users(:one)
    token = TrustedDevice.generate_token

    trusted_device = TrustedDevice.trust!(
      user: user,
      token: token,
      name: "Test browser"
    )

    cookies[:trusted_device] = token

    assert_no_difference("OtpChallenge.count") do
      post login_path, params: {
        email: user.email,
        password: "password123"
      }
    end

    assert_redirected_to root_path
    assert_equal user.id, session[:user_id]
    assert_nil session[:pending_login_user_id]
    assert_not_nil trusted_device.reload.last_used_at
  end

  test "should normalize email when logging in" do
    user = users(:one)

    post login_path, params: {
      email: user.email.upcase,
      password: "password123"
    }

    assert_redirected_to new_login_verification_path
    assert_equal user.id, session[:pending_login_user_id]
    assert_nil session[:user_id]
  end

  test "should trim whitespace when logging in" do
    user = users(:one)

    post login_path, params: {
      email: "  #{user.email}  ",
      password: "password123"
    }

    assert_redirected_to new_login_verification_path
    assert_equal user.id, session[:pending_login_user_id]
    assert_nil session[:user_id]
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
