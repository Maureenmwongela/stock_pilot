
require "test_helper"

class ProductTest < ActiveSupport::TestCase
  setup do
    @product = products(:one)
  end

  test "is valid with valid attributes" do
    assert @product.valid?
  end

  test "requires a name" do
    @product.name = nil

    assert_not @product.valid?
  end

  test "requires a SKU" do
    @product.sku = nil

    assert_not @product.valid?
  end

  test "requires a unique SKU within the same business" do
    duplicate = @product.dup

    assert_not duplicate.valid?
  end

  test "allows the same SKU in another business" do
    @product.sku = "SHARED-SKU-001"

    duplicate = @product.dup
    duplicate.business = businesses(:two)
    duplicate.category = categories(:two)

    assert duplicate.valid?
  end

  test "does not allow a category from another business" do
    @product.category = categories(:two)

    assert_not @product.valid?
    assert_includes @product.errors[:category],
                    "must belong to the selected business"
  end

  test "requires non-negative cost price" do
    @product.cost_price = -1

    assert_not @product.valid?
  end

  test "requires non-negative selling price" do
    @product.selling_price = -1

    assert_not @product.valid?
  end

  test "requires non-negative integer quantity" do
    @product.quantity = -1

    assert_not @product.valid?

    @product.quantity = 1.5

    assert_not @product.valid?
  end

  test "requires non-negative integer low stock threshold" do
    @product.low_stock_threshold = -1

    assert_not @product.valid?

    @product.low_stock_threshold = 1.5

    assert_not @product.valid?
  end

  test "requires a business" do
    @product.business = nil

    assert_not @product.valid?
    assert @product.errors[:business].any?
  end

  test "requires a category" do
    @product.category = nil

    assert_not @product.valid?
    assert @product.errors[:category].any?
  end

  test "enforces SKU uniqueness regardless of letter case" do
    duplicate = @product.dup
    duplicate.sku = @product.sku.upcase

    assert_not duplicate.valid?
    assert duplicate.errors[:sku].any?
  end

  test "allows duplicate product names within the same business" do
    duplicate = @product.dup
    duplicate.sku = "ANOTHER-UNIQUE-SKU"

    assert duplicate.valid?
  end

end
