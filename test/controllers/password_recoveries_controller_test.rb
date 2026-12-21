
require "test_helper"

class PasswordRecoveriesControllerTest < ActionDispatch::IntegrationTest
  VERIFIED_SESSION_DURATION = 10.minutes
  setup do
    @user = users(:one)
    @user.update!(email_verified_at: Time.current)
  end

  test "should request a password recovery code by verified email" do
    assert_difference("OtpChallenge.count", 1) do
      post password_recovery_path, params: {
        delivery_method: "email",
        contact: @user.email
      }
    end

    assert_redirected_to new_password_recovery_path
    assert_equal @user.id, session[:password_recovery_user_id]
    assert_nil session[:password_recovery_challenge_id]
assert_nil session[:password_recovery_verified_at]
  end

  test "should not issue a code for an unverified email" do
    @user.update!(email_verified_at: nil)

    assert_no_difference("OtpChallenge.count") do
      post password_recovery_path, params: {
        delivery_method: "email",
        contact: @user.email
      }
    end

    assert_redirected_to new_password_recovery_path
    assert_nil session[:password_recovery_user_id]
  end

  test "should not allow password changes without OTP verification" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    patch password_recovery_path, params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to new_password_recovery_path
    assert @user.reload.authenticate("password123")
  end

  test "should reject an incorrect verification code" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    post verify_password_recovery_path, params: {
      code: "000000"
    }

    assert_response :unprocessable_content
    assert_nil session[:password_recovery_challenge_id]
assert_nil session[:password_recovery_verified_at]
    assert_nil challenge.reload.consumed_at
  end

  test "should reject an expired verification code" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    challenge.update!(expires_at: 1.minute.ago)

    post verify_password_recovery_path, params: {
      code: code
    }

    assert_response :unprocessable_content
    assert_nil session[:password_recovery_challenge_id]
assert_nil session[:password_recovery_verified_at]
  end

  test "should reset password after successful OTP verification" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    post verify_password_recovery_path, params: {
      code: code
    }

    assert_redirected_to edit_password_recovery_path
assert_equal challenge.id, session[:password_recovery_challenge_id]
assert session[:password_recovery_verified_at].present?
assert_not_nil challenge.reload.consumed_at

    patch password_recovery_path, params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to login_path
    assert @user.reload.authenticate("newpassword123")
    assert_nil session[:password_recovery_user_id]
    assert_nil session[:password_recovery_challenge_id]
assert_nil session[:password_recovery_verified_at]
  end

  test "should revoke trusted devices after OTP password recovery" do
    device = TrustedDevice.trust!(
      user: @user,
      token: TrustedDevice.generate_token,
      name: "Test laptop"
    )

    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    post verify_password_recovery_path, params: {
      code: code
    }

    patch password_recovery_path, params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to login_path
    assert @user.reload.authenticate("newpassword123")
    assert_not_nil device.reload.revoked_at
    assert_not device.trusted?
  end

  test "should reject password changes after recovery authorization expires" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    post verify_password_recovery_path, params: {
      code: code
    }

    assert_redirected_to edit_password_recovery_path

    travel 11.minutes

    get edit_password_recovery_path

    assert_redirected_to new_password_recovery_path
    assert @user.reload.authenticate("password123")
  end
  test "should invalidate recovery authorization when requesting a resend" do
    post password_recovery_path, params: {
      delivery_method: "email",
      contact: @user.email
    }

    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    post verify_password_recovery_path, params: {
      code: code
    }

    assert_redirected_to edit_password_recovery_path
    assert_equal challenge.id, session[:password_recovery_challenge_id]

    post resend_password_recovery_path

    assert_nil session[:password_recovery_challenge_id]
    assert_nil session[:password_recovery_verified_at]

    patch password_recovery_path, params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to new_password_recovery_path
    assert @user.reload.authenticate("password123")
  end
end
