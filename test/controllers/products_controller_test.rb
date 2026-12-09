require "test_helper"

class ProductsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    sign_in(@user)
  end

  test "should get index" do
    get business_products_path(@business)
    assert_response :success
  end

  test "should get new" do
    get new_business_product_path(@business)
    assert_response :success
  end

  test "should create product" do
    assert_difference("Product.count", 1) do
      post business_products_path(@business), params: {
        product: {
          name: "New Test Product",
          sku: "NEW-TEST-001",
          description: "Test description",
          cost_price: 100,
          selling_price: 150,
          quantity: 10,
          low_stock_threshold: 2,
          category_id: categories(:one).id
        }
      }
    end

    assert_redirected_to business_products_path(@business)
  end

  test "should show product" do
    get business_product_path(@business, @product)
    assert_response :success
  end

  test "should get edit" do
    get edit_business_product_path(@business, @product)
    assert_response :success
  end

  test "should update product" do
    patch business_product_path(@business, @product), params: {
      product: { name: "Updated Test Product" }
    }

    assert_redirected_to business_product_path(@business, @product)
    assert_equal "Updated Test Product", @product.reload.name
  end

  test "should destroy product" do
    assert_difference("Product.count", -1) do
      delete business_product_path(@business, @product)
    end

    assert_redirected_to business_products_path(@business)
  end
end