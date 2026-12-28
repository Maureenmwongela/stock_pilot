require "test_helper"

class PurchasesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @supplier = suppliers(:one)
    @purchase = purchases(:one)
    @product = products(:one)

    sign_in(@user)
  end

  test "should get purchases index" do
    get business_purchases_path(@business)

    assert_response :success
  end

  test "should get new purchase form" do
    get new_business_purchase_path(@business)

    assert_response :success
    assert_select "form"
    assert_select "select[name='purchase[supplier_id]']"
    assert_select "select[name='purchase[items][][product_id]']"
  end

  test "should show a purchase and supplier payment form" do
    get business_purchase_path(@business, @purchase)

    assert_response :success

    assert_select "form[action='#{business_purchase_supplier_payments_path(@business, @purchase)}']"
    assert_select "input[name='supplier_payment[amount]']"
    assert_select "select[name='supplier_payment[payment_method]']"
    assert_select "input[name='supplier_payment[paid_at]']"
    assert_select "input[name='supplier_payment[reference]']"
    assert_select "textarea[name='supplier_payment[notes]']"
  end

  test "should create a purchase with valid items" do
    assert_difference("Purchase.count", 1) do
      assert_difference("PurchaseItem.count", 1) do
        post business_purchases_path(@business), params: {
          purchase: {
            supplier_id: @supplier.id,
            discount_amount: "5.00",
            items: [
              {
                product_id: @product.id,
                quantity: 2,
                unit_cost: "12.50"
              }
            ]
          }
        }
      end
    end

    created_purchase = Purchase.order(:created_at).last

    assert_redirected_to business_purchase_path(@business, created_purchase)
    assert_equal "draft", created_purchase.status
    assert_equal "unpaid", created_purchase.payment_status
    assert_equal 20.0, created_purchase.total_amount.to_f
  end

  test "should not create a purchase without items" do
    assert_no_difference("Purchase.count") do
      post business_purchases_path(@business), params: {
        purchase: {
          supplier_id: @supplier.id,
          discount_amount: "0.00",
          items: []
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not create a purchase using another business supplier" do
    assert_no_difference("Purchase.count") do
      post business_purchases_path(@business), params: {
        purchase: {
          supplier_id: suppliers(:two).id,
          items: [
            {
              product_id: @product.id,
              quantity: 1,
              unit_cost: "10.00"
            }
          ]
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not access another business's purchase" do
    get business_purchase_path(@business, purchases(:two))

    assert_response :not_found
  end

  test "should not access another user's purchases" do
    get business_purchases_path(businesses(:two))

    assert_response :not_found
  end

  test "redirects unauthenticated users from purchases index" do
    delete logout_path

    get business_purchases_path(@business)

    assert_redirected_to login_path
  end
end
