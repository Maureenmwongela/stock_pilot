require "test_helper"

class CategoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @category = categories(:one)

    sign_in(@user)
  end

  test "should get index" do
    get business_categories_path(@business)
    assert_response :success
  end

  test "should get new" do
    get new_business_category_path(@business)
    assert_response :success
  end

  test "should create category" do
    assert_difference("Category.count", 1) do
      post business_categories_path(@business), params: {
        category: { name: "New Test Category" }
      }
    end

    assert_redirected_to business_categories_path(@business)
  end

  test "should destroy category" do
    category = @business.categories.create!(name: "Unused Test Category")

    assert_difference("Category.count", -1) do
      delete business_category_path(@business, category)
    end

    assert_redirected_to business_categories_path(@business)
  end
end