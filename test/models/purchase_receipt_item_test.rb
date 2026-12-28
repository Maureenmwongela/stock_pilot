require "test_helper"

class PurchaseReceiptItemTest < ActiveSupport::TestCase
  setup do
    @receipt_item = purchase_receipt_items(:one)
  end

  test "valid receipt item fixture" do
    assert @receipt_item.valid?
  end

  test "requires a positive integer quantity received" do
    @receipt_item.quantity_received = 0
    assert_not @receipt_item.valid?

    @receipt_item.quantity_received = 1.5
    assert_not @receipt_item.valid?
  end

  test "prevents duplicate purchase items on the same receipt" do
    duplicate = PurchaseReceiptItem.new(
      purchase_receipt: @receipt_item.purchase_receipt,
      purchase_item: @receipt_item.purchase_item,
      quantity_received: 1
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:purchase_item_id], "has already been taken"
  end

  test "requires purchase item to belong to the receipt purchase" do
    wrong_purchase_item = purchase_items(:one)

    @receipt_item.purchase_item = wrong_purchase_item

    assert_not @receipt_item.valid?
    assert_includes @receipt_item.errors[:purchase_item],
                    "must belong to the receipt's purchase"
  end
  test "prevents receiving more than the ordered quantity across receipts" do
    receipt = PurchaseReceipt.create!(
      purchase: @receipt_item.purchase_receipt.purchase,
      user: @receipt_item.purchase_receipt.user,
      receipt_number: "REC-OVER-RECEIVE-TEST",
      received_at: Time.current
    )

    extra_item = PurchaseReceiptItem.new(
      purchase_receipt: receipt,
      purchase_item: @receipt_item.purchase_item,
      quantity_received: 1
    )

    assert_not extra_item.valid?

    assert_includes extra_item.errors[:quantity_received],
                    "cannot exceed the remaining ordered quantity"
  end
end
