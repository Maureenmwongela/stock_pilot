require "test_helper"

class OrderTest < ActiveSupport::TestCase
  setup do
    @order = orders(:one)
  end

  test "valid order fixture" do
    assert @order.valid?
  end

  test "requires an order number" do
    @order.order_number = nil

    assert_not @order.valid?
    assert_includes @order.errors[:order_number], "can't be blank"
  end

  test "requires a customer name" do
    @order.customer_name = nil

    assert_not @order.valid?
    assert_includes @order.errors[:customer_name], "can't be blank"
  end

  test "rejects an invalid status" do
    @order.status = "unknown"

    assert_not @order.valid?
    assert_includes @order.errors[:status], "is not included in the list"
  end

  test "rejects negative order amounts" do
    @order.total_amount = -1

    assert_not @order.valid?
    assert_not_empty @order.errors[:total_amount]
  end

  test "rejects a discount greater than the subtotal" do
    @order.discount_amount = @order.subtotal + 1
    @order.total_amount = 0

    assert_not @order.valid?
    assert_not_empty @order.errors[:discount_amount]
  end

  test "requires total to equal subtotal minus discount" do
    @order.discount_amount = 1
    @order.total_amount = @order.subtotal

    assert_not @order.valid?
    assert_not_empty @order.errors[:total_amount]
  end

  test "rejects a sale attached to an order that is not completed" do
    @order.status = "ready"
    @order.sale = Sale.new

    assert_not @order.valid?
    assert_not_empty @order.errors[:sale]
  end

  test "rejects a completed order without an associated sale" do
    @order.update_column(:status, "completed")
    @order.reload

    assert_not @order.valid?
    assert_includes @order.errors[:sale],
                    "must be present for a completed order"
  end

  test "allows fulfilment only when ready and not already linked to a sale" do
    @order.status = "ready"
    @order.sale = nil

    assert @order.fulfilment_allowed?

    @order.status = "pending"

    assert_not @order.fulfilment_allowed?
  end

  test "rejects a user who does not own the business" do
    @order.user = users(:two)

    assert_not @order.valid?
    assert_not_empty @order.errors[:user]
  end

  test "allows pending order to become confirmed" do
    assert @order.update(status: "confirmed")
    assert_equal "confirmed", @order.reload.status
  end

  test "allows pending order to become cancelled" do
    assert @order.update(status: "cancelled")
    assert_equal "cancelled", @order.reload.status
  end

  test "rejects pending order changing directly to ready" do
    assert_not @order.update(status: "ready")
    assert_equal "pending", @order.reload.status
  end

  test "prevents completed orders from changing status" do
    @order.update_column(:status, "completed")

    assert_not @order.update(status: "cancelled")
    assert_equal "completed", @order.reload.status
  end

  test "prevents cancelled orders from changing status" do
    @order.update_column(:status, "cancelled")

    assert_not @order.update(status: "pending")
    assert_equal "cancelled", @order.reload.status
  end

  test "allows confirmed order to become in progress" do
    @order.update!(status: "confirmed")

    assert @order.update(status: "in_progress")
    assert_equal "in_progress", @order.reload.status
  end

  test "allows in progress order to become ready" do
    @order.update!(status: "confirmed")
    @order.update!(status: "in_progress")

    assert @order.update(status: "ready")
    assert_equal "ready", @order.reload.status
  end

  test "allows ready order to become cancelled" do
    @order.update!(status: "confirmed")
    @order.update!(status: "in_progress")
    @order.update!(status: "ready")

    assert @order.update(status: "cancelled")
    assert_equal "cancelled", @order.reload.status
  end

  test "rejects confirmed order changing back to pending" do
    @order.update!(status: "confirmed")

    assert_not @order.update(status: "pending")
    assert_equal "confirmed", @order.reload.status
  end

  test "rejects in progress order changing back to confirmed" do
    @order.update!(status: "confirmed")
    @order.update!(status: "in_progress")

    assert_not @order.update(status: "confirmed")
    assert_equal "in_progress", @order.reload.status
  end
end