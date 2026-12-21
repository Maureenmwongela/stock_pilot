
require "test_helper"

class OtpChallengeTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "generates a six digit code and stores only its digest" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    assert_match(/\A\d{6}\z/, code)
    assert_not_equal code, challenge.code_digest
    assert BCrypt::Password.new(challenge.code_digest).is_password?(code)
    assert_equal 0, challenge.attempts
  end

  test "accepts a correct code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    assert challenge.verify_code(code)
    assert_equal 1, challenge.attempts
  end
  test "verify_and_consume! consumes a correct code immediately" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    assert challenge.verify_and_consume!(code)
    assert_not_nil challenge.reload.consumed_at
    assert_equal 1, challenge.attempts
  end

  test "verify_and_consume! prevents code reuse" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "login_verification",
      delivery_method: "email"
    )

    assert challenge.verify_and_consume!(code)
    assert_not challenge.verify_and_consume!(code)
    assert_equal 1, challenge.reload.attempts
  end
  test "rejects an incorrect code" do
    challenge, = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    assert_not challenge.verify_code("000000")
    assert_equal 1, challenge.attempts
  end

  test "rejects an expired code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    challenge.update!(expires_at: 1.minute.ago)

    assert_not challenge.verify_code(code)
    assert_equal 0, challenge.attempts
  end

  test "rejects a code after five failed attempts" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    5.times { challenge.verify_code("wrong") }

    assert_equal 5, challenge.attempts
    assert_not challenge.verify_code(code)
  end

  test "rejects a consumed code" do
    challenge, code = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email"
    )

    challenge.consume!

    assert_not challenge.verify_code(code)
  end
  test "issuing a new code invalidates the previous code" do
    first_challenge, first_code = OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    second_challenge, second_code = OtpChallenge.issue!(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    )

    assert_not first_challenge.reload.verify_code(first_code)
    assert second_challenge.reload.verify_code(second_code)
  end
  test "blocks issuing another code during the cooldown period" do
    first_challenge, = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email",
      cooldown: 60.seconds
    )

    second_result = OtpChallenge.issue!(
      user: @user,
      purpose: "password_reset",
      delivery_method: "email",
      cooldown: 60.seconds
    )

    assert_nil second_result
    assert_nil first_challenge.reload.consumed_at
  end
end
