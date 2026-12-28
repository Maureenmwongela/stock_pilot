require "test_helper"

class SupplierTest < ActiveSupport::TestCase
  setup do
    @business = businesses(:one)
  end

  test "is valid with a name and business" do
    supplier = @business.suppliers.new(name: "New Test Supplier")

    assert supplier.valid?
  end

  test "requires a name" do
    supplier = @business.suppliers.new(name: nil)

    assert_not supplier.valid?
    assert_includes supplier.errors[:name], "can't be blank"
  end

  test "does not allow duplicate names within the same business" do
    @business.suppliers.create!(name: "Duplicate Test Supplier")
    duplicate = @business.suppliers.new(name: "Duplicate Test Supplier")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end

  test "allows the same supplier name in different businesses" do
    other_business = businesses(:two)

    @business.suppliers.create!(name: "Shared Test Supplier")
    supplier = other_business.suppliers.new(name: "Shared Test Supplier")

    assert supplier.valid?
  end

  test "can be archived and restored" do
    supplier = @business.suppliers.create!(name: "Archive Test Supplier")

    supplier.archive!
    assert Supplier.archived.include?(supplier)

    supplier.restore!
    assert_not supplier.archived?
    assert Supplier.active.include?(supplier)
  end

  test "business cannot be deleted while suppliers exist" do
    @business.suppliers.create!(name: "Protected Test Supplier")

    assert_not @business.destroy
    assert @business.errors.any?
  end
end