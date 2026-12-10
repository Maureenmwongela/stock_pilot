require "test_helper"

class StockMovementsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    sign_in(@user)
  end

  test "should get stock movement history" do
    get business_product_stock_movements_path(@business, @product)

    assert_response :success
  end

  test "should get new stock movement form" do
    get new_business_product_stock_movement_path(@business, @product)

    assert_response :success
  end

  test "should record received stock" do
    assert_difference("StockMovement.count", 1) do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "received",
          amount: 5,
          notes: "New delivery"
        }
      }
    end

    assert_equal 6, @product.reload.quantity

    movement = @product.stock_movements.order(:created_at, :id).last
    assert_equal "received", movement.movement_type
    assert_equal 5, movement.quantity_change
    assert_equal 1, movement.quantity_before
    assert_equal 6, movement.quantity_after
    assert_equal @user.id, movement.user_id

    assert_redirected_to business_product_stock_movements_path(@business, @product)
  end

  test "should reject a sale when stock is insufficient" do
    assert_no_difference("StockMovement.count") do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "sold",
          amount: 2
        }
      }
    end

    assert_equal 1, @product.reload.quantity
    assert_response :unprocessable_content
  end
  test "should record a sale" do
    @product.update!(quantity: 10)

    assert_difference("StockMovement.count", 1) do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "sold",
          amount: 3,
          notes: "Customer purchase"
        }
      }
    end

    assert_equal 7, @product.reload.quantity

    movement = @product.stock_movements.order(:created_at, :id).last
    assert_equal(-3, movement.quantity_change)
    assert_equal 10, movement.quantity_before
    assert_equal 7, movement.quantity_after
  end

  test "should record damaged stock" do
    @product.update!(quantity: 10)

    assert_difference("StockMovement.count", 1) do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "damaged",
          amount: 2,
          notes: "Damaged during storage"
        }
      }
    end

    assert_equal 8, @product.reload.quantity

    movement = @product.stock_movements.order(:created_at, :id).last
    assert_equal(-2, movement.quantity_change)
    assert_equal 10, movement.quantity_before
    assert_equal 8, movement.quantity_after
  end

  test "should record a positive stock adjustment" do
    assert_difference("StockMovement.count", 1) do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "adjustment",
          amount: 4,
          notes: "Stock count correction"
        }
      }
    end

    assert_equal 5, @product.reload.quantity
  end

  test "should record a negative stock adjustment" do
    @product.update!(quantity: 10)

    assert_difference("StockMovement.count", 1) do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "adjustment",
          amount: -3,
          notes: "Stock count correction"
        }
      }
    end

    assert_equal 7, @product.reload.quantity
  end
  test "should reject a zero quantity movement" do
    assert_no_difference("StockMovement.count") do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "received",
          amount: 0
        }
      }
    end

    assert_equal 1, @product.reload.quantity
    assert_response :unprocessable_content
  end

  test "should reject an invalid movement type" do
    assert_no_difference("StockMovement.count") do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "transfer",
          amount: 5
        }
      }
    end

    assert_equal 1, @product.reload.quantity
    assert_response :unprocessable_content
  end

  test "should reject a non-numeric quantity" do
    assert_no_difference("StockMovement.count") do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "received",
          amount: "abc"
        }
      }
    end

    assert_equal 1, @product.reload.quantity
    assert_response :unprocessable_content
  end
  test "should not record stock movement for archived product" do
    @product.update!(archived_at: Time.current)

    assert_no_difference("StockMovement.count") do
      post business_product_stock_movements_path(@business, @product), params: {
        stock_movement: {
          movement_type: "received",
          amount: 5
        }
      }
    end

    assert_equal 1, @product.reload.quantity
    assert_redirected_to business_product_path(@business, @product)
  end
end