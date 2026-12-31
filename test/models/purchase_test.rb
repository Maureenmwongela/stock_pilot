
require "test_helper"

class PurchaseTest < ActiveSupport::TestCase
  setup do
    @business = businesses(:one)
    @supplier = suppliers(:one)
    @user = users(:one)

    @purchase = Purchase.new(
      business: @business,
      supplier: @supplier,
      user: @user,
      purchase_number: "PUR-NEW-TEST-001",
      status: "draft",
      payment_status: "unpaid",
      subtotal: 1000,
      discount_amount: 100,
      total_amount: 900
    )
  end

  test "is valid with correct purchase details" do
    assert @purchase.valid?
  end

  test "requires a purchase number" do
    @purchase.purchase_number = nil

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:purchase_number], "can't be blank"
  end

  test "requires a valid delivery status" do
    @purchase.status = "invalid"

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:status], "is not included in the list"
  end

  test "requires a valid payment status" do
    @purchase.payment_status = "invalid"

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:payment_status], "is not included in the list"
  end

  test "does not allow negative amounts" do
    @purchase.total_amount = -1

    assert_not @purchase.valid?
    assert @purchase.errors[:total_amount].any?
  end

  test "discount cannot exceed subtotal" do
    @purchase.discount_amount = 1200
    @purchase.total_amount = 0

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:discount_amount],
                    "cannot exceed the subtotal"
  end

  test "total must equal subtotal minus discount" do
    @purchase.total_amount = 950

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:total_amount],
                    "must equal subtotal minus discount"
  end

  test "supplier must belong to the purchase business" do
    other_supplier = businesses(:two).suppliers.create!(
      name: "Other Supplier"
    )

    @purchase.supplier = other_supplier

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:supplier],
                    "must belong to this business"
  end

  test "user must belong to the purchase business" do
    @purchase.user = users(:two)

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:user],
                    "must belong to this business"
  end

  test "allows valid delivery status transitions" do
    @purchase.save!

    @purchase.update!(status: "ordered")
    assert_equal "ordered", @purchase.status

    @purchase.update!(status: "partially_received")
    assert_equal "partially_received", @purchase.status

    PurchaseReceipt.create!(
      purchase: @purchase,
      user: @user,
      receipt_number: "REC-PURCHASE-TRANSITION-001",
      received_at: Time.current
    )

    @purchase.update!(status: "received")
    assert_equal "received", @purchase.status
  end

  test "prevents invalid delivery status transitions" do
    @purchase.save!

    @purchase.update!(status: "ordered")

    @purchase.status = "draft"

    assert_not @purchase.valid?
    assert_includes @purchase.errors[:status],
                    "cannot change from ordered to draft"
  end

  test "calculates balance due from total amount" do
    assert_equal 900, @purchase.balance_due
  end
  test "cannot be marked received without a purchase receipt" do
    @purchase.save!

    @purchase.update!(status: "ordered")

    @purchase.status = "received"

    assert_not @purchase.valid?

    assert_includes @purchase.errors[:status],
                    "cannot be marked received without a recorded receipt"
  end
  test "keeps zero-total purchases unpaid when no payments exist" do
    @purchase.subtotal = 0
    @purchase.discount_amount = 0
    @purchase.total_amount = 0
    @purchase.payment_status = "unpaid"

    @purchase.save!

    @purchase.refresh_payment_status!

    assert_equal "unpaid", @purchase.reload.payment_status
    assert_equal 0, @purchase.balance_due
  end
  test "overdue scope includes unpaid purchases past due date" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.yesterday
    )

    assert_includes Purchase.overdue, @purchase
  end

  test "overdue scope includes partially paid purchases with balance" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.yesterday,
      payment_status: "partially_paid"
    )

    SupplierPayment.create!(
      purchase: @purchase,
      user: @user,
      amount: 200,
      payment_method: "cash",
      paid_at: Time.current
    )

    assert_includes Purchase.overdue, @purchase
  end

  test "overdue scope excludes purchases that are not yet due" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.tomorrow
    )

    assert_not_includes Purchase.overdue, @purchase
  end

  test "overdue scope excludes draft purchases" do
    @purchase.update!(
      due_date: Date.yesterday
    )

    assert_not_includes Purchase.overdue, @purchase
  end

  test "overdue scope excludes cancelled purchases" do
    @purchase.update!(
      status: "cancelled",
      due_date: Date.yesterday
    )

    assert_not_includes Purchase.overdue, @purchase
  end
  test "overdue scope excludes purchases with zero outstanding balance" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.yesterday
    )

    SupplierPayment.create!(
      purchase: @purchase,
      user: @user,
      amount: 900,
      payment_method: "cash",
      paid_at: Time.current
    )

    assert_not_includes Purchase.overdue, @purchase
  end
  test "overdue? returns true for an unpaid purchase past due date" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.yesterday
    )

    assert @purchase.overdue?
  end

  test "overdue? returns false for a purchase not yet due" do
    @purchase.update!(
      status: "ordered",
      due_date: Date.tomorrow
    )

    assert_not @purchase.overdue?
  end

  test "overdue? returns false for a draft purchase" do
    @purchase.update!(
      due_date: Date.yesterday
    )

    assert_not @purchase.overdue?
  end
end
