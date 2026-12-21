
require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)
    @order = orders(:one)

    sign_in(@user)
  end

  test "should get orders index" do
    get business_orders_path(@business)

    assert_response :success
  end

  test "should get new order form" do
    get new_business_order_path(@business)

    assert_response :success
    assert_select "form"
    assert_select "select[name='order[items][][product_id]']"
  end

  test "should show an order" do
    get business_order_path(@business, @order)

    assert_response :success
  end

  test "should create an order without deducting stock" do
    original_quantity = @product.quantity

    assert_difference("Order.count", 1) do
      assert_difference("OrderItem.count", 1) do
        assert_no_difference("StockMovement.count") do
          post business_orders_path(@business), params: {
            order: {
              customer_name: "New Customer",
              customer_phone: "0712345678",
              customer_email: "new@example.com",
              discount_amount: "0.00",
              items: [
                { product_id: @product.id, quantity: 1 }
              ]
            }
          }
        end
      end
    end

    created_order = Order.order(:created_at).last

    assert_redirected_to business_order_path(@business, created_order)
    assert_equal "pending", created_order.status
    assert_equal original_quantity, @product.reload.quantity
  end

  test "should update order status" do
    patch business_order_path(@business, @order), params: {
      order: { status: "confirmed" }
    }

    assert_redirected_to business_order_path(@business, @order)
    assert_equal "confirmed", @order.reload.status
  end

  test "should reject an invalid order status transition" do
    patch business_order_path(@business, @order), params: {
      order: { status: "completed" }
    }

    assert_redirected_to business_order_path(@business, @order)
    assert_equal "pending", @order.reload.status
  end

  test "redirects unauthenticated users from orders index" do
    delete logout_path

    get business_orders_path(@business)

    assert_redirected_to login_path
  end

  test "prevents users from accessing another business orders" do
    other_business = businesses(:two)
    other_order = orders(:two)

    get business_order_path(other_business, other_order)

    assert_response :not_found
  end

  test "does not create an order using another business product" do
    assert_no_difference("Order.count") do
      post business_orders_path(@business), params: {
        order: {
          customer_name: "Unauthorized Customer",
          discount_amount: "0.00",
          items: [
            { product_id: products(:two).id, quantity: 1 }
          ]
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "does not create an order without a customer name" do
    assert_no_difference("Order.count") do
      post business_orders_path(@business), params: {
        order: {
          customer_name: "",
          discount_amount: "0.00",
          items: [
            { product_id: @product.id, quantity: 1 }
          ]
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "fulfils a ready order through the controller" do
    @order.update!(status: "confirmed")
    @order.update!(status: "in_progress")
    @order.update!(status: "ready")

    original_quantity = @product.quantity

    assert_difference("Sale.count", 1) do
      assert_difference("StockMovement.count", 1) do
        post fulfil_business_order_path(@business, @order)
      end
    end

    assert_redirected_to business_order_path(@business, @order)
    assert_equal "completed", @order.reload.status
    assert_equal original_quantity - 1, @product.reload.quantity
  end

  test "rejects fulfilment when order is not ready" do
    original_quantity = @product.quantity

    assert_no_difference("Sale.count") do
      assert_no_difference("StockMovement.count") do
        post fulfil_business_order_path(@business, @order)
      end
    end

    assert_redirected_to business_order_path(@business, @order)
    assert_equal "pending", @order.reload.status
    assert_equal original_quantity, @product.reload.quantity
  end

  test "prevents status changes on fulfilled orders" do
    @order.update!(status: "confirmed")
    @order.update!(status: "in_progress")
    @order.update!(status: "ready")

    service = Orders::Fulfil.new(order: @order, user: @user)
    assert service.call

    patch business_order_path(@business, @order), params: {
      order: { status: "cancelled" }
    }

    assert_redirected_to business_order_path(@business, @order)
    assert_equal "completed", @order.reload.status
  end
end
