require "test_helper"

class PurchaseReceiptTest < ActiveSupport::TestCase
  setup do
    @receipt = purchase_receipts(:one)
  end

  test "valid receipt fixture" do
    assert @receipt.valid?
  end

  test "requires a receipt number" do
    @receipt.receipt_number = nil

    assert_not @receipt.valid?
    assert_includes @receipt.errors[:receipt_number], "can't be blank"
  end

  test "requires a unique receipt number" do
    duplicate = PurchaseReceipt.new(
      purchase: purchases(:two),
      user: users(:two),
      receipt_number: @receipt.receipt_number,
      received_at: Time.current
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:receipt_number], "has already been taken"
  end

  test "requires received_at" do
    @receipt.received_at = nil

    assert_not @receipt.valid?
    assert_includes @receipt.errors[:received_at], "can't be blank"
  end

  test "does not allow receipts for draft purchases" do
    @receipt.purchase = purchases(:one)

    assert_not @receipt.valid?
    assert_includes @receipt.errors[:purchase],
                    "must be ordered and not fully received or cancelled"
  end

  test "requires user to belong to the purchase business" do
    @receipt.user = users(:one)

    assert_not @receipt.valid?
    assert_includes @receipt.errors[:user],
                    "must belong to the purchase's business"
  end
end
