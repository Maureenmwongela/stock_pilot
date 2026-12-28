class CreatePurchaseItems < ActiveRecord::Migration[7.1]
  def change
    create_table :purchase_items do |t|
      t.references :purchase,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :product,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.string :product_name, null: false
      t.string :sku

      t.integer :quantity, null: false

      t.decimal :unit_cost,
                precision: 12,
                scale: 2,
                null: false

      t.decimal :total_cost,
                precision: 12,
                scale: 2,
                null: false

      t.timestamps
    end

    add_index :purchase_items,
              [:purchase_id, :product_id],
              unique: true,
              name: "index_purchase_items_on_purchase_and_product"

    add_check_constraint :purchase_items,
      "quantity > 0",
      name: "purchase_items_quantity_positive"

    add_check_constraint :purchase_items,
      "unit_cost >= 0 AND total_cost >= 0",
      name: "purchase_items_costs_nonnegative"

    add_check_constraint :purchase_items,
      "total_cost = quantity * unit_cost",
      name: "purchase_items_total_consistency"
  end
end