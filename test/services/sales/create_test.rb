require "test_helper"
require "minitest/mock"

module Sales
  class CreateTest < ActiveSupport::TestCase
    setup do
      @business = businesses(:one)
      @user = users(:one)
      @product = products(:one)
    end

    test "creates a sale and records stock deduction through inventory service" do
      initial_quantity = @product.quantity

      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: 1
          }
        ]
      )

      assert_difference("Sale.count", 1) do
        assert_difference("SaleItem.count", 1) do
          assert_difference("StockMovement.count", 1) do
            assert service.call
          end
        end
      end

      sale = service.sale
      sale_item = sale.sale_items.first
      movement = sale_item.stock_movement

      assert_equal "unpaid", sale.status
      assert_equal initial_quantity - 1, @product.reload.quantity
      assert_equal "sold", movement.movement_type
      assert_equal(-1, movement.quantity_change)
      assert_equal @user, movement.user
    end

    test "saves customer details and payment due date" do
      due_date = Date.new(2027, 1, 15)

      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: 1
          }
        ],
        due_date: due_date,
        customer_name: "Jane Customer",
        customer_email: "jane@example.com",
        customer_phone: "0712345678"
      )

      assert service.call

      sale = service.sale.reload

      assert_equal due_date, sale.due_date
      assert_equal "Jane Customer", sale.customer_name
      assert_equal "jane@example.com", sale.customer_email
      assert_equal "0712345678", sale.customer_phone
    end

    test "rejects a sale when stock is insufficient" do
      initial_quantity = @product.quantity

      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: initial_quantity + 1
          }
        ]
      )

      assert_no_difference("Sale.count") do
        assert_no_difference("StockMovement.count") do
          assert_not service.call
        end
      end

      assert_equal initial_quantity, @product.reload.quantity
      assert service.errors.any?
    end

    test "rejects sales for archived products" do
      @product.update!(archived_at: Time.current)

      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: 1
          }
        ]
      )

      assert_not service.call
      assert service.errors.any?
      assert_equal 1, @product.reload.quantity
    end

    test "rejects an invalid discount" do
      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: 1
          }
        ],
        discount_amount: 1000
      )

      assert_no_difference("Sale.count") do
        assert_not service.call
      end

      assert service.errors.any?
      assert_equal 1, @product.reload.quantity
    end

    test "records an initial payment and updates sale payment status" do
        service = Sales::Create.new(
          business: @business,
          user: @user,
          items: [
            {
              product_id: @product.id,
              quantity: 1
            }
          ],
          payment_amount: 5,
          payment_method: "cash"
        )

        assert_difference("SalePayment.count", 1) do
          assert service.call
        end

        sale = service.sale

        assert_equal 5, sale.amount_paid
        assert_equal sale.total_amount - 5, sale.balance_due
        assert_equal "partially_paid", sale.status
      end

      test "rejects an initial payment with an invalid payment method" do
        initial_quantity = @product.quantity

        service = Sales::Create.new(
          business: @business,
          user: @user,
          items: [
            {
              product_id: @product.id,
              quantity: 1
            }
          ],
          payment_amount: 5,
          payment_method: "invalid_method"
        )

        assert_no_difference("Sale.count") do
          assert_no_difference("SalePayment.count") do
            assert_not service.call
          end
        end

        assert_equal initial_quantity, @product.reload.quantity
        assert service.errors.any?
      end


    test "rolls back the entire sale when inventory recording fails" do
      initial_quantity = @product.quantity

      failing_service = Object.new
      failing_service.define_singleton_method(:call) { false }
      failing_service.define_singleton_method(:errors) do
        ["Simulated inventory recording failure."]
      end

      service = Sales::Create.new(
        business: @business,
        user: @user,
        items: [
          {
            product_id: @product.id,
            quantity: 1
          }
        ]
      )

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

      assert_equal initial_quantity, @product.reload.quantity
      assert_includes service.errors, "Simulated inventory recording failure."
    end
  end
end