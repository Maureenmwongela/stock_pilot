
class AddDataIntegrityConstraints < ActiveRecord::Migration[7.1]
  def up
    # Users
    change_column_null :users, :name, false
    change_column_null :users, :email, false
    change_column_null :users, :password_digest, false

    # Businesses
    change_column_null :businesses, :name, false
    change_column_null :businesses, :business_type, false

    # Categories
    change_column_null :categories, :name, false

    # Products
    change_column_null :products, :name, false
    change_column_null :products, :sku, false
    change_column_null :products, :cost_price, false
    change_column_null :products, :selling_price, false
    change_column_null :products, :quantity, false
    change_column_null :products, :low_stock_threshold, false

    # Prevent negative inventory values and prices
    add_check_constraint :products,
                         "cost_price >= 0",
                         name: "products_cost_price_nonnegative"

    add_check_constraint :products,
                         "selling_price >= 0",
                         name: "products_selling_price_nonnegative"

    add_check_constraint :products,
                         "quantity >= 0",
                         name: "products_quantity_nonnegative"

    add_check_constraint :products,
                         "low_stock_threshold >= 0",
                         name: "products_low_stock_threshold_nonnegative"
  end

  def down
    remove_check_constraint :products,
                            name: "products_cost_price_nonnegative"

    remove_check_constraint :products,
                            name: "products_selling_price_nonnegative"

    remove_check_constraint :products,
                            name: "products_quantity_nonnegative"

    remove_check_constraint :products,
                            name: "products_low_stock_threshold_nonnegative"

    change_column_null :products, :low_stock_threshold, true
    change_column_null :products, :quantity, true
    change_column_null :products, :selling_price, true
    change_column_null :products, :cost_price, true
    change_column_null :products, :sku, true
    change_column_null :products, :name, true

    change_column_null :categories, :name, true

    change_column_null :businesses, :business_type, true
    change_column_null :businesses, :name, true

    change_column_null :users, :password_digest, true
    change_column_null :users, :email, true
    change_column_null :users, :name, true
  end
end
