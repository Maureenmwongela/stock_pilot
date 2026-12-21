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

  test "should create product with an opening stock movement" do
    assert_difference("Product.count", 1) do
      assert_difference("StockMovement.count", 1) do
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
    end

    assert_redirected_to business_products_path(@business)

    product = Product.find_by!(sku: "NEW-TEST-001")
    movement = product.stock_movements.find_by!(movement_type: "opening_stock")

    assert_equal 10, product.quantity
    assert_equal 10, movement.quantity_change
    assert_equal 0, movement.quantity_before
    assert_equal 10, movement.quantity_after
    assert_equal @user.id, movement.user_id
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
  test "should not allow stock quantity changes through product update" do
    original_quantity = @product.quantity

    patch business_product_path(@business, @product), params: {
      product: {
        name: "Updated Product",
        quantity: original_quantity + 50
      }
    }

    assert_redirected_to business_product_path(@business, @product)
    assert_equal original_quantity, @product.reload.quantity
    assert_equal "Updated Product", @product.name
  end

  test "should prevent deleting product with stock activity" do
    assert_no_difference("Product.count") do
      assert_no_difference("StockMovement.count") do
        delete business_product_path(@business, @product)
      end
    end

    assert_redirected_to business_products_path(@business)
    assert_not @product.reload.archived?
  end
  test "should preserve opening stock movement when deletion is attempted" do
    movement = StockMovement.create!(
      product: @product,
      user: @user,
      movement_type: "opening_stock",
      quantity_change: @product.quantity,
      quantity_before: 0,
      quantity_after: @product.quantity,
      notes: "Opening stock"
    )

    assert_no_difference("Product.count") do
      assert_no_difference("StockMovement.count") do
        delete business_product_path(@business, @product)
      end
    end

    assert_redirected_to business_products_path(@business)
    assert Product.exists?(@product.id)
    assert StockMovement.exists?(movement.id)
  end


test "should prevent deletion when product has genuine stock activity" do
  quantity_before = @product.quantity

  Product.transaction do
    @product.update!(quantity: quantity_before + 5)

    StockMovement.create!(
      product: @product,
      user: @user,
      movement_type: "received",
      quantity_change: 5,
      quantity_before: quantity_before,
      quantity_after: quantity_before + 5,
      notes: "Stock delivery"
    )
  end

  movement = @product.stock_movements.find_by!(movement_type: "received")

  assert_no_difference("Product.count") do
    assert_no_difference("StockMovement.count") do
      delete business_product_path(@business, @product)
    end
  end

  assert_redirected_to business_product_path(@business, @product)
  assert_equal quantity_before + 5, @product.reload.quantity
  assert StockMovement.exists?(movement.id)
  assert_not @product.archived?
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
  test "should archive product and hide it from active inventory" do
    patch archive_business_product_path(@business, @product)

    assert_redirected_to business_products_path(@business)
    assert @product.reload.archived?

    get business_products_path(@business)
    assert_response :success
    assert_select "td", text: @product.name, count: 0
  end

  test "should show archived products in archived inventory" do
    @product.update!(archived_at: Time.current)

    get archived_business_products_path(@business)

    assert_response :success
    assert_select "td", text: @product.name
  end

  test "should restore archived product to active inventory" do
    @product.update!(archived_at: Time.current)

    patch restore_business_product_path(@business, @product)

    assert_redirected_to archived_business_products_path(@business)
    assert_not @product.reload.archived?

    get business_products_path(@business)
    assert_response :success
    assert_select "td", text: @product.name
  end
  test "should preserve stock history when archiving product" do
    StockMovement.create!(
      product: @product,
      user: @user,
      movement_type: "received",
      quantity_change: 5,
      quantity_before: 1,
      quantity_after: 6,
      notes: "Test delivery"
    )
    movement_count = @product.stock_movements.count
    assert_no_difference("StockMovement.count") do
      patch archive_business_product_path(@business, @product)
    end

    assert_equal movement_count, @product.stock_movements.count
    assert @product.reload.archived?
  end

  test "should not allow editing an archived product" do
    @product.archive!

    get edit_business_product_path(@business, @product)

    assert_redirected_to archived_business_products_path(@business)
    assert @product.reload.archived?
  end

  test "should not allow updating an archived product" do
    @product.archive!
    original_name = @product.name

    patch business_product_path(@business, @product), params: {
      product: { name: "Changed Archived Product" }
    }

    assert_redirected_to archived_business_products_path(@business)
    assert_equal original_name, @product.reload.name
    assert @product.archived?
  end

end