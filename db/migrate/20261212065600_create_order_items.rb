class CreateOrderItems < ActiveRecord::Migration[7.1]
  def change
    create_table :order_items do |t|
      t.references :order,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :product,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.string :product_name, null: false
      t.integer :quantity, null: false

      t.decimal :unit_price,
                precision: 12,
                scale: 2,
                null: false

      t.decimal :total_price,
                precision: 12,
                scale: 2,
                null: false

      t.timestamps
    end

    add_index :order_items,
              [:order_id, :product_id],
              unique: true

    add_check_constraint :order_items,
      "quantity > 0",
      name: "order_items_positive_quantity"

    add_check_constraint :order_items,
      "unit_price >= 0 AND total_price >= 0",
      name: "order_items_nonnegative_prices"

    add_check_constraint :order_items,
      "total_price = quantity * unit_price",
      name: "order_items_total_consistency"
  end
end