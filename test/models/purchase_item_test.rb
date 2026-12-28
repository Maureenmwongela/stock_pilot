require "test_helper"

class PurchaseItemTest < ActiveSupport::TestCase
  setup do
    @business = businesses(:one)
    @product = products(:one)

    @purchase = Purchase.create!(
      business: @business,
      supplier: suppliers(:one),
      user: users(:one),
      purchase_number: "PUR-ITEM-TEST-001",
      status: "draft",
      payment_status: "unpaid",
      subtotal: 1000,
      discount_amount: 0,
      total_amount: 1000
    )

    @purchase_item = PurchaseItem.new(
      purchase: @purchase,
      product: @product,
      product_name: @product.name,
      sku: @product.sku,
      quantity: 10,
      unit_cost: 50,
      total_cost: 500
    )
  end

  test "is valid with correct purchase item details" do
    assert @purchase_item.valid?
  end

  test "requires a product name" do
    @purchase_item.product_name = nil

    assert_not @purchase_item.valid?
    assert_includes @purchase_item.errors[:product_name], "can't be blank"
  end

  test "requires a positive integer quantity" do
    @purchase_item.quantity = 0

    assert_not @purchase_item.valid?
  end

  test "requires nonnegative costs" do
    @purchase_item.unit_cost = -1

    assert_not @purchase_item.valid?
  end

  test "total cost must equal quantity multiplied by unit cost" do
    @purchase_item.total_cost = 600

    assert_not @purchase_item.valid?
    assert_includes @purchase_item.errors[:total_cost],
                    "must equal quantity multiplied by unit cost"
  end

  test "product must belong to the purchase business" do
    @purchase_item.product = products(:two)

    assert_not @purchase_item.valid?
    assert_includes @purchase_item.errors[:product],
                    "must belong to the purchase's business"
  end

  test "does not allow the same product twice in one purchase" do
    @purchase_item.save!

    duplicate = PurchaseItem.new(
      purchase: @purchase,
      product: @product,
      product_name: @product.name,
      sku: @product.sku,
      quantity: 5,
      unit_cost: 50,
      total_cost: 250
    )

    assert_not duplicate.valid?
    assert duplicate.errors[:product_id].any?
  end
end