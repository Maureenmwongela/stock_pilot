require "test_helper"

class SalesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    sign_in(@user)
  end

  test "should get sales index" do
    get business_sales_path(@business)

    assert_response :success
  end

  test "should get new sale form" do
    get new_business_sale_path(@business)

    assert_response :success
    assert_select "form"
    assert_select "select[name='sale[items][][product_id]']"
  end

  test "should create an unpaid credit sale and deduct stock" do
    assert_difference("Sale.count", 1) do
      assert_difference("SaleItem.count", 1) do
        assert_difference("StockMovement.count", 1) do
          post business_sales_path(@business), params: {
            sale: {
              items: [
                { product_id: @product.id, quantity: 1 },
                { product_id: "", quantity: "" }
              ],
              discount_amount: "0.00",
              payment_amount: "0.00"
            }
          }
        end
      end
    end

    sale = Sale.order(:created_at).last

    assert_redirected_to business_sale_path(@business, sale)
    assert_equal "unpaid", sale.status
    assert_equal BigDecimal("9.99"), sale.total_amount
    assert_equal 0, sale.amount_paid
    assert_equal 0, @product.reload.quantity

    movement = sale.sale_items.first.stock_movement
    assert_equal "sold", movement.movement_type
    assert_equal(-1, movement.quantity_change)
  end

  test "should create a partially paid sale" do
    post business_sales_path(@business), params: {
      sale: {
        items: [
          { product_id: @product.id, quantity: 1 }
        ],
        discount_amount: "0.00",
        payment_amount: "4.00",
        payment_method: "cash"
      }
    }

    sale = Sale.order(:created_at).last

    assert_redirected_to business_sale_path(@business, sale)
    assert_equal "partially_paid", sale.status
    assert_equal BigDecimal("4.00"), sale.amount_paid
    assert_equal BigDecimal("5.99"), sale.balance_due
    payment = sale.sale_payments.last

    assert_equal BigDecimal("4.00"), payment.amount
    assert_equal "cash", payment.payment_method
    assert_equal @user.id, payment.user_id
  end

  test "should reject a sale with an incomplete item row" do
    assert_no_difference("Sale.count") do
      post business_sales_path(@business), params: {
        sale: {
          items: [
            { product_id: @product.id, quantity: "" }
          ],
          discount_amount: "0.00",
          payment_amount: "0.00"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not create a sale using another business product" do
    assert_no_difference("Sale.count") do
      post business_sales_path(@business), params: {
        sale: {
          items: [
            { product_id: products(:two).id, quantity: 1 }
          ],
          discount_amount: "0.00",
          payment_amount: "0.00"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not create a sale using an archived product" do
    @product.archive!

    original_quantity = @product.quantity

    assert_no_difference("Sale.count") do
      assert_no_difference("StockMovement.count") do
        post business_sales_path(@business), params: {
          sale: {
            items: [
              { product_id: @product.id, quantity: 1 }
            ],
            discount_amount: "0.00",
            payment_amount: "0.00"
          }
        }
      end
    end

    assert_response :unprocessable_content
    assert_equal original_quantity, @product.reload.quantity
    assert @product.archived?
  end

end