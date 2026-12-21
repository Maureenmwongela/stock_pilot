require "test_helper"

class TrustedDeviceTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @token = TrustedDevice.generate_token
  end

  test "generates a secure random token" do
    token = TrustedDevice.generate_token

    assert_match(/\A[0-9a-f]{64}\z/, token)
    assert_not_equal token, TrustedDevice.generate_token
  end

  test "stores only the token digest" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    assert_equal TrustedDevice.digest_token(@token), device.token_digest
    assert_not_equal @token, device.token_digest
    assert_equal "My laptop", device.name
  end

  test "rejects a blank token" do
    assert_raises(ArgumentError) do
      TrustedDevice.trust!(
        user: @user,
        token: " ",
        name: "My laptop"
      )
    end

    assert_equal 0, @user.trusted_devices.count
  end

  test "recognizes an active trusted device" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    assert device.trusted?
    assert_includes TrustedDevice.active, device
  end

  test "rejects an expired device" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    device.update!(expires_at: 1.minute.ago)

    assert_not device.trusted?
    assert_not_includes TrustedDevice.active, device
  end

  test "rejects a revoked device" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    device.revoke!

    assert_not device.trusted?
    assert_not_includes TrustedDevice.active, device
  end

  test "updates the last used timestamp" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    old_timestamp = 1.day.ago
    device.update!(last_used_at: old_timestamp)

    device.touch_usage!

    assert_operator device.reload.last_used_at, :>, old_timestamp
  end
  test "finds an active device using its original token" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    found = TrustedDevice.find_active_for(
      user: @user,
      token: @token
    )

    assert_equal device, found
  end

  test "does not find a device belonging to another user" do
    TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    assert_nil TrustedDevice.find_active_for(
      user: users(:two),
      token: @token
    )
  end

  test "does not find an expired device" do
    device = TrustedDevice.trust!(
      user: @user,
      token: @token,
      name: "My laptop"
    )

    device.update!(expires_at: 1.minute.ago)

    assert_nil TrustedDevice.find_active_for(
      user: @user,
      token: @token
    )
  end
end