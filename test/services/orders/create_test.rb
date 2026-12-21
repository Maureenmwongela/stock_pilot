
require "test_helper"
require "minitest/mock"

module Orders
  class CreateTest < ActiveSupport::TestCase
    setup do
      @user = users(:one)
      @business = businesses(:one)
      @product = products(:one)
      @original_quantity = @product.quantity
    end

    test "creates an order with item price snapshots" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Jane Customer",
        items: [
          { product_id: @product.id, quantity: 2 }
        ]
      )

      assert_difference("Order.count", 1) do
        assert_difference("OrderItem.count", 1) do
          assert_no_difference("StockMovement.count") do
            assert service.call
          end
        end
      end

      order = service.order
      item = order.order_items.first

      assert_equal "pending", order.status
      assert_equal "Jane Customer", order.customer_name
      assert_equal BigDecimal("19.98"), order.subtotal
      assert_equal BigDecimal("19.98"), order.total_amount
      assert_equal @product.selling_price, item.unit_price
      assert_equal 2, item.quantity
      assert_equal @original_quantity, @product.reload.quantity
    end

    test "applies a valid discount" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Discount Customer",
        items: [
          { product_id: @product.id, quantity: 1 }
        ],
        discount_amount: "2.00"
      )

      assert service.call
      assert_equal BigDecimal("9.99"), service.order.subtotal
      assert_equal BigDecimal("2.00"), service.order.discount_amount
      assert_equal BigDecimal("7.99"), service.order.total_amount
    end

    test "rejects a discount greater than the subtotal" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Invalid Discount",
        items: [
          { product_id: @product.id, quantity: 1 }
        ],
        discount_amount: "20.00"
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
    end

    test "rejects an invalid quantity" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Invalid Quantity",
        items: [
          { product_id: @product.id, quantity: 0 }
        ]
      )

      assert_not service.call
      assert_not_empty service.errors
      assert_equal @original_quantity, @product.reload.quantity
    end

    test "rejects a product from another business" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Other Business Product",
        items: [
          { product_id: products(:two).id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
    end

    test "rejects duplicate products in the same order" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Duplicate Product",
        items: [
          { product_id: @product.id, quantity: 1 },
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
    end

    test "rejects malformed order items" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Malformed Order",
        items: []
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
      assert_equal @original_quantity, @product.reload.quantity
    end

    test "rejects an archived product" do
      @product.archive!

      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Archived Product Customer",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
      assert @product.reload.archived?
      assert_equal @original_quantity, @product.quantity
    end

    test "rolls back order creation when an order item is invalid" do
      original_new = OrderItem.method(:new)

      invalid_order_item = lambda do |*args, **kwargs|
        item = original_new.call(*args, **kwargs)
        item.product_name = nil
        item
      end

      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Rollback Customer",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      OrderItem.stub(:new, invalid_order_item) do
        assert_no_difference("Order.count") do
          assert_no_difference("OrderItem.count") do
            assert_not service.call
          end
        end
      end

      assert_not_empty service.errors
      assert_equal @original_quantity, @product.reload.quantity
    end

    test "rejects a user who does not own the business" do
      service = Orders::Create.new(
        business: @business,
        user: users(:two),
        customer_name: "Unauthorized Customer",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "You are not authorized to create orders for this business."
    end

    test "rejects a non-numeric discount" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Invalid Discount Customer",
        discount_amount: "invalid",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "Enter a valid discount that does not exceed the subtotal."
    end

    test "rejects a negative discount" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Negative Discount Customer",
        discount_amount: -100,
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "Enter a valid discount that does not exceed the subtotal."
    end

    test "rejects a malformed product ID" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Invalid Product Customer",
        items: [
          { product_id: "abc123", quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "Each order item must have a valid product and positive whole-number quantity."
    end

    test "rejects decimal quantities" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Decimal Quantity Customer",
        items: [
          { product_id: @product.id, quantity: "1.5" }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "Each order item must have a valid product and positive whole-number quantity."
    end

    test "rejects an order without a customer name" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_not_empty service.errors
    end

    test "rejects an order item that is not a hash" do
      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Malformed Item Customer",
        items: ["invalid item"]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "Each order item must contain a product and quantity."
    end

    test "rejects an order without a user" do
      service = Orders::Create.new(
        business: @business,
        user: nil,
        customer_name: "Missing User Customer",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert_no_difference("Order.count") do
        assert_not service.call
      end

      assert_includes service.errors,
                      "You are not authorized to create orders for this business."
    end

    test "saves optional customer and delivery details" do
      expected_at = 3.days.from_now

      service = Orders::Create.new(
        business: @business,
        user: @user,
        customer_name: "Jane Customer",
        customer_phone: "0712345678",
        customer_email: "jane@example.com",
        expected_at: expected_at,
        notes: "Deliver in the afternoon.",
        items: [
          { product_id: @product.id, quantity: 1 }
        ]
      )

      assert service.call

      order = service.order

      assert_equal "0712345678", order.customer_phone
      assert_equal "jane@example.com", order.customer_email
      assert_equal expected_at.to_time.change(usec: 0),
                   order.expected_at.to_time.change(usec: 0)
      assert_equal "Deliver in the afternoon.", order.notes
    end
  end
end
