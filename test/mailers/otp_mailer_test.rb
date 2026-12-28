
require "test_helper"

class OtpMailerTest < ActionMailer::TestCase
  setup do
    @user = users(:one)
    @code = "482951"
  end

  test "sends verification code to the user's email" do
    mail = OtpMailer.verification_code(
      @user,
      @code,
      "password_reset"
    )

    assert_equal [@user.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Your StockPilot verification code", mail.subject
  end

  test "includes the code and expiry information in the email" do
    mail = OtpMailer.verification_code(
      @user,
      @code,
      "password_reset"
    )

    assert_match @code, mail.body.encoded
    assert_match(/5 minutes/, mail.body.encoded)
    assert_match(/password reset/i, mail.body.encoded)
  end
end
