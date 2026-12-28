
require "test_helper"

class SupplierPaymentTest < ActiveSupport::TestCase
  setup do
    @purchase = purchases(:one)
    @user = users(:one)
  end

  def build_payment(attributes = {})
    SupplierPayment.new(
      {
        purchase: @purchase,
        user: @user,
        amount: 100,
        payment_method: "mpesa",
        paid_at: Time.current
      }.merge(attributes)
    )
  end

  test "is valid with correct payment details" do
    assert build_payment.valid?
  end

  test "requires a positive amount" do
    assert_not build_payment(amount: 0).valid?
    assert_not build_payment(amount: -10).valid?
  end

  test "requires a supported payment method" do
    assert_not build_payment(payment_method: "crypto").valid?
  end

  test "requires a payment date" do
    assert_not build_payment(paid_at: nil).valid?
  end

  test "rejects payments greater than the outstanding balance" do
    payment = build_payment(amount: 901)

    assert_not payment.valid?
    assert_includes payment.errors[:amount],
                    "cannot exceed the outstanding purchase balance"
  end

  test "rejects payments from users who do not own the business" do
    payment = build_payment(user: users(:two))

    assert_not payment.valid?
    assert_includes payment.errors[:user],
                    "must belong to the purchase's business"
  end

  test "rejects payments on cancelled purchases" do
    @purchase.update_column(:status, "cancelled")

    payment = build_payment

    assert_not payment.valid?
    assert_includes payment.errors[:purchase],
                    "cannot accept payments when cancelled"
  end
end
