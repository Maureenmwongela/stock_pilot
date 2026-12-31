require "test_helper"

class LowStockAlertTest < ActiveSupport::TestCase
  test "is valid when business owns the product" do
    alert = LowStockAlert.new(
      product: products(:one),
      business: businesses(:one)
    )

    assert_predicate alert, :valid?
  end

  test "is invalid when business does not own the product" do
    alert = LowStockAlert.new(
      product: products(:one),
      business: businesses(:two)
    )

    assert_not alert.valid?
    assert_includes alert.errors[:business],
                    "must match the product's business"
  end

  test "requires a product" do
    alert = LowStockAlert.new(business: businesses(:one))

    assert_not alert.valid?
    assert_includes alert.errors[:product], "must exist"
  end

  test "requires a business" do
    alert = LowStockAlert.new(product: products(:one))

    assert_not alert.valid?
    assert_includes alert.errors[:business], "must exist"
  end

  test "allows only one unresolved alert per product" do
    LowStockAlert.create!(
      product: products(:one),
      business: businesses(:one),
      alerted_at: Time.current
    )

    duplicate = LowStockAlert.new(
      product: products(:one),
      business: businesses(:one),
      alerted_at: Time.current
    )

    assert_raises(ActiveRecord::RecordNotUnique) do
      duplicate.save!(validate: false)
    end
  end

  test "allows a new alert after the previous alert is resolved" do
    previous_alert = LowStockAlert.create!(
      product: products(:one),
      business: businesses(:one),
      alerted_at: Time.current
    )

    previous_alert.update!(resolved_at: Time.current)

    new_alert = LowStockAlert.new(
      product: products(:one),
      business: businesses(:one),
      alerted_at: Time.current
    )

    assert_predicate new_alert, :valid?
    assert new_alert.save
  end
end