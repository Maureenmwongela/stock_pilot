require "test_helper"
require "minitest/mock"

module Orders
  class FulfilTest < ActiveSupport::TestCase
    setup do
      @user = users(:one)
      @business = businesses(:one)
      @product = products(:one)
      @order = orders(:one)

      @order.update!(status: "confirmed")
      @order.update!(status: "in_progress")
      @order.update!(status: "ready")

      @original_quantity = @product.quantity
    end

    test "fulfils a ready order and deducts stock" do
      service = Orders::Fulfil.new(order: @order, user: @user)

      assert_difference("Sale.count", 1) do
        assert_difference("SaleItem.count", 1) do
          assert_difference("StockMovement.count", 1) do
            assert service.call
          end
        end
      end

      sale = service.sale
      assert_equal @order.due_date, sale.due_date
      assert_equal @order.customer_name, sale.customer_name
      assert_equal @order.customer_email, sale.customer_email
      assert_equal @order.customer_phone, sale.customer_phone
      sale_item = sale.sale_items.first
      movement = sale_item.stock_movement

      assert_equal "completed", @order.reload.status
      assert_equal sale.id, @order.sale_id
      assert_equal "unpaid", sale.status
      assert_equal @order.total_amount, sale.total_amount
      assert_equal @original_quantity - 1, @product.reload.quantity

      assert_equal @product.id, sale_item.product_id
      assert_equal BigDecimal("9.99"), sale_item.unit_price
      assert_equal 1, sale_item.quantity

      assert_equal "sold", movement.movement_type
      assert_equal(-1, movement.quantity_change)
      assert_equal @original_quantity, movement.quantity_before
      assert_equal @original_quantity - 1, movement.quantity_after
    end

    test "rejects fulfilment when order is not ready" do
      @order.update_column(:status, "pending")

      service = Orders::Fulfil.new(order: @order, user: @user)

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert_equal "pending", @order.reload.status
      assert_equal @original_quantity, @product.reload.quantity
      assert_not_empty service.errors
    end

    test "rejects fulfilment when stock is insufficient" do
      @product.update!(quantity: 0)

      service = Orders::Fulfil.new(order: @order, user: @user)

      assert_no_difference("Sale.count") do
        assert_no_difference("SaleItem.count") do
          assert_no_difference("StockMovement.count") do
            assert_not service.call
          end
        end
      end

      assert_equal "ready", @order.reload.status
      assert_nil @order.sale_id
      assert_equal 0, @product.reload.quantity
      assert_not_empty service.errors
    end

    test "rejects fulfilment for an archived product" do
      @product.archive!

      service = Orders::Fulfil.new(order: @order, user: @user)

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert_equal "ready", @order.reload.status
      assert_nil @order.sale_id
      assert_not_empty service.errors
    end

    test "rejects fulfilment by another user" do
      other_user = users(:two)

      service = Orders::Fulfil.new(order: @order, user: other_user)

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert_equal "ready", @order.reload.status
      assert_equal @original_quantity, @product.reload.quantity
      assert_not_empty service.errors
    end

    test "rejects fulfilment when user is missing" do
      service = Orders::Fulfil.new(order: @order, user: nil)

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert_equal "ready", @order.reload.status
      assert_equal @original_quantity, @product.reload.quantity
      assert_not_empty service.errors
    end

    test "does not fulfil an order twice" do
      first_service = Orders::Fulfil.new(order: @order, user: @user)

      assert first_service.call

      quantity_after_first_fulfilment = @product.reload.quantity

      second_service = Orders::Fulfil.new(order: @order, user: @user)

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not second_service.call
        end
      end

      assert_equal quantity_after_first_fulfilment, @product.reload.quantity
      assert_equal "completed", @order.reload.status
    end

    test "rolls back order fulfilment when inventory recording fails" do
      failing_service = Object.new
      failing_service.define_singleton_method(:call) { false }
      failing_service.define_singleton_method(:errors) do
        ["Simulated inventory recording failure."]
      end

      service = Orders::Fulfil.new(order: @order, user: @user)

      Inventory::RecordMovement.stub(
        :new,
        ->(*args, **kwargs) { failing_service }
      ) do
        assert_no_difference("Sale.count") do
          assert_no_difference("SaleItem.count") do
            assert_no_difference("StockMovement.count") do
              assert_not service.call
            end
          end
        end
      end

      assert_equal "ready", @order.reload.status
      assert_nil @order.sale_id
      assert_equal @original_quantity, @product.reload.quantity
      assert_includes service.errors, "Simulated inventory recording failure."
    end

  end
end
