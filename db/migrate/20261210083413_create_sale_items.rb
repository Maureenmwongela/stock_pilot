class CreateSaleItems < ActiveRecord::Migration[7.1]
  def change
    create_table :sale_items do |t|
      t.references :sale, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true

      t.integer :quantity, null: false
      t.decimal :unit_price, precision: 12, scale: 2, null: false
      t.decimal :total_price, precision: 12, scale: 2, null: false

      t.timestamps
    end

    add_check_constraint :sale_items,
      "quantity > 0",
      name: "sale_items_quantity_positive"

    add_check_constraint :sale_items,
      "unit_price >= 0 AND total_price >= 0",
      name: "sale_items_prices_nonnegative"

    add_check_constraint :sale_items,
      "total_price = quantity * unit_price",
      name: "sale_items_total_consistency"

    add_index :sale_items,
      [:sale_id, :product_id],
      unique: true,
      name: "index_sale_items_on_sale_and_product"
  end
end