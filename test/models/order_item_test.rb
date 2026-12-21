
require "test_helper"

class OrderItemTest < ActiveSupport::TestCase
  setup do
    @order_item = order_items(:one)
  end

  test "valid order item fixture" do
    assert @order_item.valid?
  end

  test "requires a product name" do
    @order_item.product_name = nil

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:product_name]
  end

  test "requires a positive whole number quantity" do
    @order_item.quantity = 0

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:quantity]
  end

  test "rejects negative quantity" do
    @order_item.quantity = -1

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:quantity]
  end

  test "rejects fractional quantity" do
    @order_item.quantity = 1.5

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:quantity]
  end

  test "rejects negative unit price" do
    @order_item.unit_price = -1

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:unit_price]
  end

  test "rejects negative total price" do
    @order_item.total_price = -1

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:total_price]
  end

  test "requires total price to equal quantity multiplied by unit price" do
    @order_item.quantity = 2
    @order_item.unit_price = 9.99
    @order_item.total_price = 9.99

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:total_price]
  end

  test "allows a correctly calculated total price" do
    @order_item.quantity = 2
    @order_item.unit_price = 9.99
    @order_item.total_price = 19.98

    assert @order_item.valid?
  end

  test "rejects a product belonging to another business" do
    @order_item.product = products(:two)

    assert_not @order_item.valid?
    assert_not_empty @order_item.errors[:product]
  end

  test "prevents updating an item belonging to a fulfilled order" do
    order = orders(:one)

    sale = order.business.sales.create!(
      user: order.user,
      receipt_number: "SP-TEST-FULFILLED-001",
      subtotal: order.subtotal,
      discount_amount: order.discount_amount || 0,
      total_amount: order.total_amount,
      sold_at: Time.current,
      status: "unpaid"
    )

    order.update!(status: "confirmed")
    order.update!(status: "in_progress")
    order.update!(status: "ready")
    order.update!(status: "completed", sale: sale)

    original_quantity = @order_item.reload.quantity
    @order_item.quantity = original_quantity + 1

    assert_not @order_item.save
    assert_includes @order_item.errors.full_messages,
                    "Items belonging to a fulfilled order cannot be modified."
    assert_equal original_quantity, @order_item.reload.quantity
  end

  test "prevents deleting an item belonging to a fulfilled order" do
    order = orders(:one)

    sale = order.business.sales.create!(
      user: order.user,
      receipt_number: "SP-TEST-FULFILLED-002",
      subtotal: order.subtotal,
      discount_amount: order.discount_amount || 0,
      total_amount: order.total_amount,
      sold_at: Time.current,
      status: "unpaid"
    )

    order.update!(status: "confirmed")
    order.update!(status: "in_progress")
    order.update!(status: "ready")
    order.update!(status: "completed", sale: sale)

    assert_not @order_item.destroy
    assert_includes @order_item.errors.full_messages,
                    "Items belonging to a fulfilled order cannot be deleted."
    assert OrderItem.exists?(@order_item.id)
  end
end
