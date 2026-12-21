
require "test_helper"

class Authentication::SendOtpTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "sends an email verification code to an unverified email address" do
    @user.update!(email_verified_at: nil)

    assert_difference("OtpChallenge.count", 1) do
      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "email_verification",
        delivery_method: "email"
      ).call

      assert result[:success]
      assert_nil result[:error]
    end
  end

  test "rejects password reset codes sent to an unverified email address" do
    @user.update!(email_verified_at: nil)

    assert_no_difference("OtpChallenge.count") do
      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "password_reset",
        delivery_method: "email"
      ).call

      assert_not result[:success]
      assert_equal(
        "Unable to send a verification code. Please try again.",
        result[:error]
      )
    end
  end

  test "rejects SMS when the phone number is not verified" do
    @user.update!(
      phone_number: "+254712345678",
      phone_verified_at: nil
    )

    assert_no_difference("OtpChallenge.count") do
      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "login_verification",
        delivery_method: "sms"
      ).call

      assert_not result[:success]
    end
  end

  test "enforces the resend cooldown" do
    Authentication::SendOtp.new(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    ).call

    assert_no_difference("OtpChallenge.count") do
      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "email_verification",
        delivery_method: "email"
      ).call

      assert_not result[:success]
      assert_equal(
        "Please wait before requesting another code.",
        result[:error]
      )
    end
  end

  test "handles email delivery failure safely" do
    challenge = nil

    mailer = Object.new
    mailer.define_singleton_method(:deliver_now) do
      raise StandardError, "SMTP unavailable"
    end

    OtpMailer.define_singleton_method(:verification_code) do |*|
      mailer
    end

    begin
      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "email_verification",
        delivery_method: "email"
      ).call

      challenge = OtpChallenge.order(:created_at).last

      assert_not result[:success]
      assert_equal(
        "Unable to send a verification code. Please try again.",
        result[:error]
      )
      assert_not_nil challenge.consumed_at
    ensure
      OtpMailer.singleton_class.remove_method(:verification_code)
    end
  end
end