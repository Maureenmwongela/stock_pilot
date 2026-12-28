require "test_helper"

class Purchases::ReceiveTest < ActiveSupport::TestCase
  setup do
    @business = businesses(:one)
    @user = users(:one)
    @product = products(:one)

    @purchase = Purchase.create!(
      business: @business,
      supplier: suppliers(:one),
      user: @user,
      purchase_number: "PUR-RECEIVE-TEST-001",
      status: "ordered",
      payment_status: "unpaid",
      subtotal: 250,
      discount_amount: 0,
      total_amount: 250
    )

    @purchase_item = PurchaseItem.create!(
      purchase: @purchase,
      product: @product,
      product_name: @product.name,
      sku: @product.sku,
      quantity: 5,
      unit_cost: 50,
      total_cost: 250
    )
  end

  test "supports partial delivery followed by final delivery" do
    first_delivery = build_service(quantity: 2)

    assert_difference("PurchaseReceipt.count", 1) do
      assert first_delivery.call, first_delivery.errors.join(", ")
    end

    assert_equal "partially_received", @purchase.reload.status
    assert_equal 3, @product.reload.quantity
    assert_equal 2,
                 first_delivery.receipt.purchase_receipt_items.sum(:quantity_received)

    second_delivery = build_service(quantity: 3)

    assert_difference("PurchaseReceipt.count", 1) do
      assert second_delivery.call, second_delivery.errors.join(", ")
    end

    assert_equal "received", @purchase.reload.status
    assert_equal 6, @product.reload.quantity
    assert_not_nil @purchase.received_at
  end

  test "rejects quantities greater than the remaining order quantity" do
    service = build_service(quantity: 6)

    assert_no_difference("PurchaseReceipt.count") do
      assert_not service.call
    end

    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
    assert_match(/remain to be received/, service.errors.join)
  end

  test "rolls back receipt when product is archived" do
    @product.update!(archived_at: Time.current)

    service = build_service(quantity: 2)

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
    assert_match(/archived/i, service.errors.join)
  end
  test "rejects malformed receipt items" do
    service = Purchases::Receive.new(
      purchase: @purchase,
      user: @user,
      items: ["invalid"]
    )

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert service.errors.any?
  end
  test "rejects duplicate purchase items in one receipt" do
    service = Purchases::Receive.new(
      purchase: @purchase,
      user: @user,
      items: [
        {
          purchase_item_id: @purchase_item.id,
          quantity_received: 1
        },
        {
          purchase_item_id: @purchase_item.id,
          quantity_received: 1
        }
      ]
    )

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert_match(/more than once/, service.errors.join)
    assert_equal "ordered", @purchase.reload.status
  end
  test "rejects purchase items belonging to another purchase" do
    another_purchase = Purchase.create!(
      business: @business,
      supplier: suppliers(:one),
      user: @user,
      purchase_number: "PUR-RECEIVE-TEST-002",
      status: "ordered",
      payment_status: "unpaid",
      subtotal: 100,
      discount_amount: 0,
      total_amount: 100
    )

    another_item = PurchaseItem.create!(
  purchase: another_purchase,
  product: @product,
  product_name: @product.name,
  sku: @product.sku,
  quantity: 2,
  unit_cost: 50,
  total_cost: 100
)

    service = Purchases::Receive.new(
      purchase: @purchase,
      user: @user,
      items: [
        {
          purchase_item_id: another_item.id,
          quantity_received: 1
        }
      ]
    )

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert_match(/does not belong/, service.errors.join)
    assert_equal "ordered", @purchase.reload.status
  end

  test "rejects receiving goods for an already received purchase" do
    PurchaseReceipt.create!(
      purchase: @purchase,
      user: @user,
      receipt_number: "REC-ALREADY-RECEIVED-001",
      received_at: Time.current
    )

    @purchase.update!(status: "received")

    service = build_service(quantity: 1)

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert_match(/Only ordered or partially received/, service.errors.join)
    assert_equal "received", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
  end
  test "rejects receiving goods by a user who does not own the business" do
    another_user = users(:two)

    service = Purchases::Receive.new(
      purchase: @purchase,
      user: another_user,
      items: [
        {
          purchase_item_id: @purchase_item.id,
          quantity_received: 1
        }
      ]
    )

    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        assert_not service.call
      end
    end

    assert_match(/must own the purchase's business/, service.errors.join)
    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
  end

  test "rejects zero negative and fractional received quantities" do
    ["0", "-1", "1.5"].each do |quantity|
      service = Purchases::Receive.new(
        purchase: @purchase,
        user: @user,
        items: [
          {
            purchase_item_id: @purchase_item.id,
            quantity_received: quantity
          }
        ]
      )

      assert_no_difference("PurchaseReceipt.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert service.errors.any?
    end

    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
  end
  private

  def build_service(quantity:)
    Purchases::Receive.new(
      purchase: @purchase,
      user: @user,
      items: [
        {
          purchase_item_id: @purchase_item.id,
          quantity_received: quantity
        }
      ]
    )
  end
end
