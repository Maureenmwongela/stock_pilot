require "test_helper"

class Purchases::CreateTest < ActiveSupport::TestCase
  setup do
    @business = businesses(:one)
    @user = users(:one)
    @supplier = suppliers(:one)
    @product = products(:one)
  end

  def build_service(attributes = {})
  Purchases::Create.new(
    **{
      business: @business,
      user: @user,
      supplier_id: @supplier.id,
      items: [
        {
          product_id: @product.id,
          quantity: 2,
          unit_cost: "12.50"
        }
      ],
      discount_amount: "5.00"
    }.merge(attributes)
  )
end

  test "creates a purchase with valid items" do
    service = build_service

    assert_difference("Purchase.count", 1) do
      assert_difference("PurchaseItem.count", 1) do
        assert service.call
      end
    end

    purchase = service.purchase

    assert_equal @business, purchase.business
    assert_equal @supplier, purchase.supplier
    assert_equal @user, purchase.user
    assert_equal "draft", purchase.status
    assert_equal "unpaid", purchase.payment_status
    assert_equal 25.00, purchase.subtotal
    assert_equal 5.00, purchase.discount_amount
    assert_equal 20.00, purchase.total_amount

    item = purchase.purchase_items.first
    assert_equal @product.name, item.product_name
    assert_equal @product.sku, item.sku
    assert_equal 2, item.quantity
    assert_equal 12.50, item.unit_cost
    assert_equal 25.00, item.total_cost
  end

  test "rejects a supplier from another business" do
    service = build_service(supplier_id: suppliers(:two).id)

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end

  test "rejects a product from another business" do
    service = build_service(
      items: [
        {
          product_id: products(:two).id,
          quantity: 2,
          unit_cost: 10
        }
      ]
    )

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end

  test "rejects archived products" do
    @product.archive!
    service = build_service

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end
  end

  test "rejects an empty item list" do
    service = build_service(items: [])

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end
  end

  test "rejects invalid quantities" do
    service = build_service(
      items: [
        {
          product_id: @product.id,
          quantity: 0,
          unit_cost: 10
        }
      ]
    )

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end
  end

  test "rejects a discount greater than the subtotal" do
    service = build_service(discount_amount: "100.00")

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end
  end
  test "rejects an invalid discount amount" do
    service = build_service(discount_amount: "abc")

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end
  test "rejects discounts with more than two decimal places" do
    service = build_service(discount_amount: "5.999")

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert_includes service.errors,
                    "Enter a valid discount with no more than two decimal places."
  end
  test "rejects unit costs with more than two decimal places" do
    service = build_service(
      items: [
        {
          product_id: @product.id,
          quantity: 2,
          unit_cost: "12.345"
        }
      ]
    )

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end
  test "rejects non-numeric unit costs" do
    service = build_service(
      items: [
        {
          product_id: @product.id,
          quantity: 2,
          unit_cost: "abc"
        }
      ]
    )

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end
  test "rejects nil purchase items" do
    service = build_service(items: [nil])

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end

  test "rejects malformed purchase items" do
    service = build_service(items: ["invalid"])

    assert_no_difference("Purchase.count") do
      assert_not service.call
    end

    assert service.errors.any?
  end
end
