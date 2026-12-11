require "test_helper"

class SalePaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    sign_in(@user)

    @sale = Sales::Create.new(
      business: @business,
      user: @user,
      items: [{ product_id: @product.id, quantity: 1 }],
      discount_amount: "0.00",
      payment_amount: "0.00"
    ).tap do |service|
      raise service.errors.join(", ") unless service.call
    end.sale
  end

  test "should record an additional payment and update sale status" do
    assert_difference("SalePayment.count", 1) do
      post business_sale_sale_payments_path(@business, @sale), params: {
        sale_payment: {
          amount: "4.00",
          payment_method: "mpesa",
          reference: "TEST123"
        }
      }
    end

    assert_redirected_to business_sale_path(@business, @sale)

    @sale.reload
    assert_equal "partially_paid", @sale.status
    assert_equal BigDecimal("4.00"), @sale.amount_paid
    assert_equal BigDecimal("5.99"), @sale.balance_due
    payment = @sale.sale_payments.last
    assert_equal "mpesa", payment.payment_method
    assert_equal "TEST123", payment.reference
    assert_equal @user.id, payment.user_id
  end

  test "should mark sale completed when full balance is paid" do
    post business_sale_sale_payments_path(@business, @sale), params: {
      sale_payment: {
        amount: "9.99",
        payment_method: "cash"
      }
    }

    assert_redirected_to business_sale_path(@business, @sale)

    @sale.reload
    assert_equal "completed", @sale.status
    assert_equal BigDecimal("0"), @sale.balance_due
    payment = @sale.sale_payments.last

    assert_equal BigDecimal("9.99"), payment.amount
    assert_equal "cash", payment.payment_method
    assert_equal @user.id, payment.user_id
  end

  test "should reject payment greater than outstanding balance" do
    assert_no_difference("SalePayment.count") do
      post business_sale_sale_payments_path(@business, @sale), params: {
        sale_payment: {
          amount: "10.00",
          payment_method: "cash"
        }
      }
    end

    assert_redirected_to business_sale_path(@business, @sale)
    assert_equal "unpaid", @sale.reload.status
  end

  test "should reject invalid payment method" do
    assert_no_difference("SalePayment.count") do
      post business_sale_sale_payments_path(@business, @sale), params: {
        sale_payment: {
          amount: "2.00",
          payment_method: "cheque"
        }
      }
    end

    assert_redirected_to business_sale_path(@business, @sale)
    assert_equal "unpaid", @sale.reload.status
  end

  test "should not allow another business user to record payment" do
    other_user = users(:two)

    post logout_path
    sign_in(other_user)

    assert_no_difference("SalePayment.count") do
      post business_sale_sale_payments_path(@business, @sale), params: {
        sale_payment: {
          amount: "2.00",
          payment_method: "cash"
        }
      }
    end

    assert_response :not_found
  end
end