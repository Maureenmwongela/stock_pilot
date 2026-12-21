
require "test_helper"

class BusinessTest < ActiveSupport::TestCase
  test "should be valid with correct attributes" do
    business = Business.new(
      name: "New Retail Shop",
      business_type: "Retail",
      user: users(:one)
    )

    assert business.valid?
  end

  test "should require a name" do
    business = Business.new(
      name: "",
      business_type: "Retail",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:name].any?
  end

  test "should require a business type" do
    business = Business.new(
      name: "Test Shop",
      business_type: "",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:business_type].any?
  end

  test "should reject unsupported business types" do
    business = Business.new(
      name: "Test Shop",
      business_type: "Unsupported",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:business_type].any?
  end

  test "should require an associated user" do
    business = Business.new(
      name: "Test Shop",
      business_type: "Retail"
    )

    assert_not business.valid?
    assert business.errors[:user].any?
  end

  test "should allow a blank email address" do
    business = Business.new(
      name: "Test Shop",
      business_type: "Retail",
      email: "",
      user: users(:one)
    )

    assert business.valid?
  end

  test "should reject an invalid email address" do
    business = Business.new(
      name: "Test Shop",
      business_type: "Retail",
      email: "invalid-email",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:email].any?
  end

  test "should belong to a user" do
    assert_equal users(:one), businesses(:one).user
  end
  test "should accept supported currencies" do
    %w[KES USD GBP EUR TZS UGX ZAR NGN].each do |currency|
      business = Business.new(
        name: "Currency Test Shop",
        business_type: "Retail",
        currency: currency,
        user: users(:one)
      )

      assert business.valid?, "#{currency} should be supported"
    end
  end

  test "should reject unsupported currencies" do
    business = Business.new(
      name: "Currency Test Shop",
      business_type: "Retail",
      currency: "XYZ",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:currency].any?
  end

  test "should require a currency" do
    business = Business.new(
      name: "Currency Test Shop",
      business_type: "Retail",
      currency: "",
      user: users(:one)
    )

    assert_not business.valid?
    assert business.errors[:currency].any?
  end
end
