class AddStockTrackingAndArchiving < ActiveRecord::Migration[7.1]
  def change
    add_column :products, :archived_at, :datetime

    create_table :stock_movements do |t|
      t.references :product, null: false, foreign_key: true
      t.references :user, null: true, foreign_key: { on_delete: :nullify }

      t.string :movement_type, null: false
      t.integer :quantity_change, null: false
      t.integer :quantity_before, null: false
      t.integer :quantity_after, null: false
      t.text :notes

      t.timestamps
    end

    add_index :stock_movements, [:product_id, :created_at]

    add_index :stock_movements,
              :product_id,
              unique: true,
              where: "movement_type = 'opening_stock'",
              name: "index_stock_movements_unique_opening_stock"

    add_check_constraint :stock_movements,
                         "movement_type IN ('opening_stock', 'received', 'sold', 'damaged', 'adjustment')",
                         name: "stock_movements_valid_type"

    add_check_constraint :stock_movements,
                         "quantity_before >= 0 AND quantity_after >= 0",
                         name: "stock_movements_nonnegative_balances"

    add_check_constraint :stock_movements,
                         "quantity_after = quantity_before + quantity_change",
                         name: "stock_movements_balance_consistency"

    add_check_constraint :stock_movements,
                         "(movement_type = 'opening_stock' AND quantity_before = 0 AND quantity_change >= 0) OR (movement_type = 'received' AND quantity_change > 0) OR (movement_type IN ('sold', 'damaged') AND quantity_change < 0) OR (movement_type = 'adjustment' AND quantity_change <> 0)",
                         name: "stock_movements_valid_direction"

    reversible do |direction|
      direction.up do
        execute <<~SQL
          INSERT INTO stock_movements (
            product_id,
            user_id,
            movement_type,
            quantity_change,
            quantity_before,
            quantity_after,
            notes,
            created_at,
            updated_at
          )
          SELECT
            id,
            NULL,
            'opening_stock',
            quantity,
            0,
            quantity,
            'Historical opening balance recorded during stock tracking setup.',
            CURRENT_TIMESTAMP,
            CURRENT_TIMESTAMP
          FROM products
        SQL
      end
    end
  end
end