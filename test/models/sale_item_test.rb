
require "test_helper"

class SaleItemTest < ActiveSupport::TestCase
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
    @sale_item = @sale.sale_items.first
  end

  test "valid sale item should be valid" do
    assert @sale_item.valid?
  end

  test "should reject zero quantity" do
    @sale_item.quantity = 0

    assert_not @sale_item.valid?
    assert @sale_item.errors[:quantity].any?
  end

  test "should reject negative unit price" do
    @sale_item.unit_price = -1

    assert_not @sale_item.valid?
    assert @sale_item.errors[:unit_price].any?
  end

  test "should reject an incorrect total price" do
    @sale_item.total_price = BigDecimal("5.00")

    assert_not @sale_item.valid?
    assert_includes @sale_item.errors[:total_price],
                    "must equal quantity multiplied by unit price"
  end

  test "should reject a product from another business" do
    other_product = products(:two)
    @sale_item.product = other_product

    assert_not @sale_item.valid?
    assert_includes @sale_item.errors[:product],
                    "must belong to the same business as the sale"
  end

  test "should reject an archived product" do
    @product.update_column(:archived_at, Time.current)

    assert_not @sale_item.valid?
    assert_includes @sale_item.errors[:product],
                    "is archived and cannot be sold"
  end
end
