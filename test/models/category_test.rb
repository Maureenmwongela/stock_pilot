
require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "should be valid with a name and business" do
    category = Category.new(
      name: "Clothing",
      business: businesses(:one)
    )

    assert category.valid?
  end

  test "should require a name" do
    category = Category.new(
      name: "",
      business: businesses(:one)
    )

    assert_not category.valid?
    assert category.errors[:name].any?
  end

  test "should require a business" do
    category = Category.new(name: "Electronics")

    assert_not category.valid?
    assert category.errors[:business].any?
  end

  test "should reject duplicate names within the same business" do
    existing_category = categories(:one)

    category = Category.new(
      name: existing_category.name,
      business: businesses(:one)
    )

    assert_not category.valid?
    assert category.errors[:name].any?
  end

  test "should reject duplicate names regardless of case" do
    existing_category = categories(:one)

    category = Category.new(
      name: existing_category.name.upcase,
      business: businesses(:one)
    )

    assert_not category.valid?
    assert category.errors[:name].any?
  end

  test "should allow the same category name in different businesses" do
    category = Category.new(
      name: categories(:one).name,
      business: businesses(:two)
    )

    assert category.valid?
  end

  test "should not allow deletion while products are assigned" do
    category = categories(:one)

    assert_not category.destroy
    assert category.errors.any?
    assert Category.exists?(category.id)
  end
end
