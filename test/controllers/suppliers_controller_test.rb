require "test_helper"

class SuppliersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @supplier = suppliers(:one)

    sign_in(@user)
  end

  test "should get index" do
    get business_suppliers_path(@business)
    assert_response :success
  end

  test "should get new" do
    get new_business_supplier_path(@business)
    assert_response :success
  end

  test "should create supplier" do
    assert_difference("Supplier.count", 1) do
      post business_suppliers_path(@business), params: {
        supplier: {
          name: "New Test Supplier",
          contact_person: "Jane",
          phone: "0711111111",
          email: "jane@example.com",
          address: "Nairobi",
          notes: "Test supplier"
        }
      }
    end

    assert_redirected_to business_suppliers_path(@business)
  end

  test "should get edit" do
    get edit_business_supplier_path(@business, @supplier)
    assert_response :success
  end

  test "should update supplier" do
    patch business_supplier_path(@business, @supplier), params: {
      supplier: { name: "Updated Supplier Name" }
    }

    assert_redirected_to business_suppliers_path(@business)
    assert_equal "Updated Supplier Name", @supplier.reload.name
  end

  test "should not update supplier with invalid data" do
    patch business_supplier_path(@business, @supplier), params: {
      supplier: { name: "" }
    }

    assert_response :unprocessable_content
    assert_equal "ABC Suppliers", @supplier.reload.name
  end

  test "should archive supplier" do
    patch archive_business_supplier_path(@business, @supplier)

    assert_redirected_to business_suppliers_path(@business)
    assert @supplier.reload.archived?
  end

  test "should restore supplier" do
    @supplier.archive!

    patch restore_business_supplier_path(@business, @supplier)

    assert_redirected_to business_suppliers_path(@business)
    assert_not @supplier.reload.archived?
  end

  test "should not edit another business's supplier" do
    get edit_business_supplier_path(@business, suppliers(:two))
    assert_response :not_found
  end

  test "should not update another business's supplier" do
    other_supplier = suppliers(:two)
    original_name = other_supplier.name

    patch business_supplier_path(@business, other_supplier), params: {
      supplier: { name: "Unauthorized Change" }
    }

    assert_response :not_found
    assert_equal original_name, other_supplier.reload.name
  end

  test "should not archive another business's supplier" do
    other_supplier = suppliers(:two)

    patch archive_business_supplier_path(@business, other_supplier)

    assert_response :not_found
    assert_not other_supplier.reload.archived?
  end

  test "should not access another user's suppliers" do
    get business_suppliers_path(businesses(:two))
    assert_response :not_found
  end
  test "should require login to access suppliers" do
    reset!

    get business_suppliers_path(@business)

    assert_redirected_to login_path
  end
end
