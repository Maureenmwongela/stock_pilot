
require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "should require a name" do
    user = User.new(name: "", email: "newuser@example.com", password: "password123")

    assert_not user.valid?
    assert_includes user.errors[:name], "can't be blank"
  end

  test "should require an email" do
    user = User.new(name: "Test User", email: "", password: "password123")

    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
  end

  test "should reject invalid email addresses" do
    user = User.new(name: "Test User", email: "invalid-email", password: "password123")

    assert_not user.valid?
    assert user.errors[:email].any?
  end

  test "should reject duplicate email addresses regardless of case" do
    existing_user = users(:one)

    user = User.new(
      name: "Duplicate User",
      email: existing_user.email.upcase,
      password: "password123"
    )

    assert_not user.valid?
    assert user.errors[:email].any?
  end

  test "should normalize email before saving" do
    user = User.create!(
      name: "New Test User",
      email: "  NEWUSER@EXAMPLE.COM  ",
      password: "password123"
    )

    assert_equal "newuser@example.com", user.email
  end

  test "should reject passwords shorter than eight characters" do
    user = User.new(name: "Test User", email: "short@example.com", password: "short")

    assert_not user.valid?
    assert user.errors[:password].any?
  end

  test "should authenticate with the correct password" do
    assert users(:one).authenticate("password123")
  end

  test "should reject an incorrect password" do
    assert_not users(:one).authenticate("wrongpassword")
  end
end
