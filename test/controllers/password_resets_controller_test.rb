
require "test_helper"
require "minitest/mock"

class PasswordResetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(email_verified_at: Time.current)

    PasswordResetMailer.default_url_options = {
      host: "localhost:3000"
    }
  end

  test "should send reset instructions to a verified email" do
    assert_emails 1 do
      post password_resets_path, params: { email: @user.email }
    end

    assert_redirected_to new_password_reset_path
    assert_match "password reset instructions", flash[:notice]
  end

  test "should enforce a 15-minute cooldown between reset emails" do
    assert_emails 1 do
      post password_resets_path, params: { email: @user.email }
    end

    assert_not_nil @user.reload.password_reset_sent_at

    assert_no_emails do
      post password_resets_path, params: { email: @user.email }
    end

    assert_redirected_to new_password_reset_path
  end

  test "should handle password reset email delivery failure safely" do
    PasswordResetMailer.stub :reset_email, ->(*) {
      raise StandardError, "SMTP failure"
    } do
      post password_resets_path, params: { email: @user.email }
    end

    assert_redirected_to new_password_reset_path
    assert_match "If an account exists", flash[:notice]
    assert_not_nil @user.reload.password_reset_sent_at
  end

  test "should not send reset instructions to an unverified email" do
    @user.update!(email_verified_at: nil)

    assert_no_emails do
      post password_resets_path, params: { email: @user.email }
    end

    assert_redirected_to new_password_reset_path
    assert_match "If an account exists", flash[:notice]
  end

  test "should return the same response for an unknown email" do
    assert_no_emails do
      post password_resets_path, params: {
        email: "unknown@example.com"
      }
    end

    assert_redirected_to new_password_reset_path
    assert_match "If an account exists", flash[:notice]
  end

  test "should reject an invalid reset token" do
    get edit_password_reset_path(id: "invalid-token")

    assert_redirected_to new_password_reset_path
    assert_match "invalid or has expired", flash[:alert]
  end

  test "should reset password with a valid token" do
    token = @user.generate_token_for(:password_reset)

    patch password_reset_path(id: token), params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to login_path
    assert @user.reload.authenticate("newpassword123")
  end

  test "should revoke trusted devices after password reset" do
    device = TrustedDevice.trust!(
      user: @user,
      token: TrustedDevice.generate_token,
      name: "Test laptop"
    )

    token = @user.generate_token_for(:password_reset)

    patch password_reset_path(id: token), params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_not_nil device.reload.revoked_at
    assert_not device.trusted?
  end

  test "should reject an expired reset token" do
    token = @user.generate_token_for(:password_reset)

    travel 16.minutes

    patch password_reset_path(id: token), params: {
      user: {
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    }

    assert_redirected_to new_password_reset_path
    assert @user.reload.authenticate("password123")
  end

  test "should not reset password when confirmation does not match" do
    token = @user.generate_token_for(:password_reset)

    patch password_reset_path(id: token), params: {
      user: {
        password: "newpassword123",
        password_confirmation: "differentpassword123"
      }
    }

    assert_response :unprocessable_content
    assert @user.reload.authenticate("password123")
  end
end
