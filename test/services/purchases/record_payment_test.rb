require "test_helper"

class Purchases::RecordPaymentTest < ActiveSupport::TestCase
  setup do
    @purchase = purchases(:one)
    @user = users(:one)
  end

  def record_payment(attributes = {})
    Purchases::RecordPayment.new(
      **{
        purchase: @purchase,
        user: @user,
        amount: 100,
        payment_method: "mpesa",
        paid_at: Time.current
      }.merge(attributes)
    )
  end

  test "records a partial payment and updates purchase status" do
    service = record_payment

    assert_difference("SupplierPayment.count", 1) do
      assert service.call
    end

    assert_equal "partially_paid", @purchase.reload.payment_status
    assert_equal 100, @purchase.amount_paid
    assert_equal 800, @purchase.balance_due
  end

  test "records a full payment and marks purchase as paid" do
    service = record_payment(amount: 900)

    assert service.call

    assert_equal "paid", @purchase.reload.payment_status
    assert_equal 0, @purchase.balance_due
  end

  test "rejects a payment greater than the outstanding balance" do
    service = record_payment(amount: 901)

    assert_no_difference("SupplierPayment.count") do
      assert_not service.call
    end

    assert_includes service.errors,
                    "Amount cannot exceed the outstanding purchase balance"
  end

  test "rejects payments on cancelled purchases" do
    @purchase.update_column(:status, "cancelled")
    service = record_payment

    assert_no_difference("SupplierPayment.count") do
      assert_not service.call
    end

    assert_includes service.errors,
                    "Cancelled purchases cannot accept payments"
  end

  test "rejects payments from users who do not own the business" do
    service = record_payment(user: users(:two))

    assert_no_difference("SupplierPayment.count") do
      assert_not service.call
    end
  end
  test "records multiple partial payments against the remaining balance" do
    first_payment = record_payment(amount: 300)

    assert first_payment.call
    assert_equal 600, @purchase.reload.balance_due

    second_payment = record_payment(amount: 600)

    assert second_payment.call
    assert_equal "paid", @purchase.reload.payment_status
    assert_equal 0, @purchase.balance_due

    assert_equal 900, @purchase.amount_paid
  end
end
