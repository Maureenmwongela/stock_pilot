require "test_helper"

class PasswordResetMailerTest < ActionMailer::TestCase
  setup do
    @user = users(:one)
    @token = "test-password-reset-token"
    PasswordResetMailer.default_url_options = { host: "localhost:3000" }
  end

  test "sends password reset email to the user's email" do
    mail = PasswordResetMailer.reset_email(@user, @token)

    assert_equal [@user.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Reset your StockPilot password", mail.subject
  end

  test "includes the reset link and expiry information" do
    mail = PasswordResetMailer.reset_email(@user, @token)

    assert_match @token, mail.body.encoded
    assert_match(/15 minutes/, mail.body.encoded)
    assert_match(/reset your password/i, mail.body.encoded)
  end
end
