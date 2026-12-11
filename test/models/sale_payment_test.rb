
require "test_helper"

class SalePaymentTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    service = Sales::Create.new(
      business: @business,
      user: @user,
      items: [{ product_id: @product.id, quantity: 1 }],
      discount_amount: "0.00",
      payment_amount: "0.00"
    )

    raise service.errors.join(", ") unless service.call

    @sale = service.sale

    @payment = @sale.sale_payments.new(
      user: @user,
      amount: BigDecimal("4.00"),
      payment_method: "cash",
      paid_at: Time.current
    )
  end

  test "valid payment should be valid" do
    assert @payment.valid?
  end

  test "should reject zero payment amount" do
    @payment.amount = 0

    assert_not @payment.valid?
    assert @payment.errors[:amount].any?
  end

  test "should reject an invalid payment method" do
    @payment.payment_method = "cheque"

    assert_not @payment.valid?
    assert @payment.errors[:payment_method].any?
  end

  test "should reject payment above outstanding balance" do
    @payment.amount = BigDecimal("10.00")

    assert_not @payment.valid?
    assert_includes @payment.errors[:amount],
                    "cannot exceed the outstanding sale balance"
  end

  test "should reject a payment from another business user" do
    @payment.user = users(:two)

    assert_not @payment.valid?
    assert_includes @payment.errors[:user],
                    "must own the business associated with this sale"
  end

  test "should reject payments for cancelled sales" do
    @sale.update_column(:status, "cancelled")

    assert_not @payment.valid?
    assert_includes @payment.errors[:sale],
                    "is cancelled and cannot receive payments"
  end

  test "should reject a missing payment date" do
    @payment.paid_at = nil

    assert_not @payment.valid?
    assert @payment.errors[:paid_at].any?
  end
end
