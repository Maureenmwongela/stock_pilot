
require "test_helper"

class LoginVerificationsControllerTest < ActionDispatch::IntegrationTest
    setup do
        @user = users(:one)

        post login_path, params: {
          email: @user.email,
          password: "password123"
        }

        assert_response :redirect
        assert_redirected_to new_login_verification_path
      end

  test "should display login verification page" do
    get new_login_verification_path

    assert_response :success
  end

  test "should verify device with correct code and trust device" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    assert_difference("TrustedDevice.count", 1) do
      post verify_login_verification_path, params: { code: code }
    end

    assert_redirected_to root_path
    assert_not_nil challenge.reload.consumed_at
    assert_equal @user.id, session[:user_id]
    assert_nil session[:pending_login_user_id]

    device = TrustedDevice.order(:created_at).last
    assert_equal @user.id, device.user_id
    assert device.trusted?
    assert cookies[:trusted_device].present?
  end

  test "should reject an incorrect code" do
    OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    assert_no_difference("TrustedDevice.count") do
      post verify_login_verification_path, params: { code: "000000" }
    end

    assert_response :unprocessable_content
    assert_nil session[:user_id]
  end

  test "should reject an expired code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    challenge.update!(expires_at: 1.minute.ago)

    assert_no_difference("TrustedDevice.count") do
      post verify_login_verification_path, params: { code: code }
    end

    assert_response :unprocessable_content
    assert_nil session[:user_id]
  end

  test "should reject verification without a pending user" do
    delete logout_path

    post verify_login_verification_path, params: { code: "123456" }

    assert_redirected_to login_path
    assert_nil session[:user_id]
  end

  test "should resend a login verification code" do
    OtpChallenge.where(
      user: @user,
      purpose: "login_verification"
    ).update_all(created_at: 61.seconds.ago)

    assert_difference("OtpChallenge.count", 1) do
      post resend_login_verification_path
    end

    assert_redirected_to new_login_verification_path

    challenge = OtpChallenge.order(:created_at).last
    assert_equal @user.id, challenge.user_id
    assert_equal "login_verification", challenge.purpose
    assert_equal "email", challenge.delivery_method
    assert_nil challenge.consumed_at
  end

  test "should enforce resend cooldown" do
    OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    assert_no_difference("OtpChallenge.count") do
      post resend_login_verification_path
    end

    assert_redirected_to new_login_verification_path
  end

  test "should reject resend without a pending user" do
    delete logout_path

    assert_no_difference("OtpChallenge.count") do
      post resend_login_verification_path
    end

    assert_redirected_to login_path
  end
end
