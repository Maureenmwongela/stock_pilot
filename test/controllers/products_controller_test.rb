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
  test "should search products by name" do
    get business_products_path(@business), params: {
      search: @product.name
    }

    assert_response :success
    assert_select "td", text: @product.name
  end

  test "should search products by SKU" do
    get business_products_path(@business), params: {
      search: @product.sku
    }

    assert_response :success
    assert_select "td", text: @product.sku
  end

  test "should not show products from another business in search results" do
    get business_products_path(@business), params: {
      search: products(:two).name
    }

    assert_response :success
    assert_select "td", text: products(:two).name, count: 0
  end
  test "should filter products to show low stock only" do
    get business_products_path(@business), params: {
      filter: "low_stock"
    }

    assert_response :success
    assert_select "tbody tr", count: 1
    assert_select "span", text: "Low Stock"
  end

  test "should combine product search with low stock filter" do
    get business_products_path(@business), params: {
      search: @product.name,
      filter: "low_stock"
    }

    assert_response :success
    assert_select "span", text: "Low Stock"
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

  test "should not access another user's business products" do
    get business_products_path(businesses(:two))

    assert_response :not_found
  end

  test "should not access another user's product" do
    get business_product_path(@business, products(:two))

    assert_response :not_found
  end

  test "should not create products for another user's business" do
    assert_no_difference("Product.count") do
      post business_products_path(businesses(:two)), params: {
        product: {
          name: "Unauthorized Product",
          sku: "UNAUTHORIZED-001",
          cost_price: 100,
          selling_price: 150,
          quantity: 5,
          low_stock_threshold: 2,
          category_id: categories(:two).id
        }
      }
    end

    assert_response :not_found
  end
  test "should not create product with invalid attributes" do
    assert_no_difference("Product.count") do
      post business_products_path(@business), params: {
        product: {
          name: "",
          sku: "",
          cost_price: -10,
          selling_price: 150,
          quantity: -5,
          low_stock_threshold: 2,
          category_id: categories(:one).id
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not update product with invalid attributes" do
    original_name = @product.name

    patch business_product_path(@business, @product), params: {
      product: { name: "", selling_price: -10 }
    }

    assert_response :unprocessable_content
    assert_equal original_name, @product.reload.name
  end

  test "should not create product using another business's category" do
    assert_no_difference("Product.count") do
      post business_products_path(@business), params: {
        product: {
          name: "Invalid Category Product",
          sku: "INVALID-CATEGORY-001",
          cost_price: 100,
          selling_price: 150,
          quantity: 5,
          low_stock_threshold: 2,
          category_id: categories(:two).id
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should not update another business's product" do
    patch business_product_path(@business, products(:two)), params: {
      product: { name: "Unauthorized Update" }
    }

    assert_response :not_found
  end

  test "should not delete another business's product" do
    assert_no_difference("Product.count") do
      delete business_product_path(@business, products(:two))
    end

    assert_response :not_found
  end

  test "should redirect visitors from the products page" do
    delete logout_path

    get business_products_path(@business)

    assert_redirected_to login_path
  end

end