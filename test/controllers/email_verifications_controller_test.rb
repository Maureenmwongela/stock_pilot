
require "test_helper"

class EmailVerificationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(email_verified_at: nil)

    post login_path, params: {
      email: @user.email,
      password: "password123"
    }
  end

  test "should verify email with a correct code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    post email_verification_path, params: { code: code }

    assert_redirected_to root_path
    assert @user.reload.email_verified?
    assert_not_nil challenge.reload.consumed_at
    assert_equal @user.id, session[:user_id]
    assert_nil session[:pending_user_id]
  end

  test "should reject an incorrect code" do
    OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    post email_verification_path, params: { code: "000000" }

    assert_response :unprocessable_content
    assert_not @user.reload.email_verified?
    assert_nil session[:user_id]
  end

  test "should reject an expired code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    challenge.update!(expires_at: 1.minute.ago)

    post email_verification_path, params: { code: code }

    assert_response :unprocessable_content
    assert_not @user.reload.email_verified?
    assert_nil session[:user_id]
  end

  test "should reject verification without a pending user" do
    delete logout_path

    post email_verification_path, params: { code: "123456" }

    assert_redirected_to register_path
  end

  test "should resend an email verification code" do
    OtpChallenge.where(
      user: @user,
      purpose: "email_verification"
    ).update_all(created_at: 61.seconds.ago)

    assert_difference("OtpChallenge.count", 1) do
      post resend_email_verification_path
    end

    assert_redirected_to new_email_verification_path

    challenge = OtpChallenge.order(:created_at).last

    assert_equal @user.id, challenge.user_id
    assert_equal "email_verification", challenge.purpose
    assert_equal "email", challenge.delivery_method
    assert_nil challenge.consumed_at
  end

  test "should enforce cooldown when resending a verification code" do
    OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    assert_no_difference("OtpChallenge.count") do
      post resend_email_verification_path
    end

    assert_redirected_to new_email_verification_path

    challenge = OtpChallenge.order(:created_at).last
    assert_nil challenge.consumed_at
  end

  test "should reject resend without a pending user" do
    delete logout_path

    assert_no_difference("OtpChallenge.count") do
      post resend_email_verification_path
    end

    assert_redirected_to register_path
  end
end
