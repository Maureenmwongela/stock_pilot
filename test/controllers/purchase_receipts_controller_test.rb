require "test_helper"

class PurchaseReceiptsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    sign_in(@user)

    @purchase = Purchase.create!(
      business: @business,
      supplier: suppliers(:one),
      user: @user,
      purchase_number: "PUR-RECEIPT-CONTROLLER-001",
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

  test "records a purchase delivery successfully" do
    assert_difference("PurchaseReceipt.count", 1) do
      assert_difference("PurchaseReceiptItem.count", 1) do
        assert_difference("StockMovement.count", 1) do
          post business_purchase_purchase_receipts_path(
            @business,
            @purchase
          ), params: {
            purchase_receipt: {
              delivery_reference: "DELIVERY-001",
              notes: "First delivery",
              items: [
                {
                  purchase_item_id: @purchase_item.id,
                  quantity_received: 2
                }
              ]
            }
          }
        end
      end
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "partially_received", @purchase.reload.status
    assert_equal 3, @product.reload.quantity

    receipt = PurchaseReceipt.order(:created_at).last
    assert_equal "DELIVERY-001", receipt.delivery_reference
    assert_equal "First delivery", receipt.notes
    assert_equal @user, receipt.user
  end

  test "rejects receiving more than the remaining quantity" do
    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        post business_purchase_purchase_receipts_path(
          @business,
          @purchase
        ), params: {
          purchase_receipt: {
            items: [
              {
                purchase_item_id: @purchase_item.id,
                quantity_received: 6
              }
            ]
          }
        }
      end
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
  end

  test "rejects an empty receipt" do
    assert_no_difference("PurchaseReceipt.count") do
      post business_purchase_purchase_receipts_path(
        @business,
        @purchase
      ), params: {
        purchase_receipt: {
          items: []
        }
      }
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "ordered", @purchase.reload.status
  end

  test "does not allow receiving another business's purchase" do
    assert_no_difference("PurchaseReceipt.count") do
      post business_purchase_purchase_receipts_path(
        @business,
        purchases(:two)
      ), params: {
        purchase_receipt: {
          items: [
            {
              purchase_item_id: purchase_items(:two).id,
              quantity_received: 1
            }
          ]
        }
      }
    end

    assert_response :not_found
  end

  test "redirects unauthenticated users" do
    delete logout_path

    post business_purchase_purchase_receipts_path(
      @business,
      @purchase
    ), params: {
      purchase_receipt: {
        items: [
          {
            purchase_item_id: @purchase_item.id,
            quantity_received: 1
          }
        ]
      }
    }

    assert_redirected_to login_path
    assert_equal "ordered", @purchase.reload.status
  end
  test "rejects receipt submissions with only blank quantities" do
    assert_no_difference("PurchaseReceipt.count") do
      assert_no_difference("StockMovement.count") do
        post business_purchase_purchase_receipts_path(
          @business,
          @purchase
        ), params: {
          purchase_receipt: {
            items: [
              {
                purchase_item_id: @purchase_item.id,
                quantity_received: ""
              }
            ]
          }
        }
      end
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "ordered", @purchase.reload.status
    assert_equal 1, @product.reload.quantity
    assert flash[:alert].present?
  end
end
