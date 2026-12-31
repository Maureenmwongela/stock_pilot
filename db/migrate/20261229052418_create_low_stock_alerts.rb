class CreateLowStockAlerts < ActiveRecord::Migration[7.1]
  def change
    create_table :low_stock_alerts do |t|
      t.references :product,
                   null: false,
                   foreign_key: true,
                   index: false

      t.references :business,
                   null: false,
                   foreign_key: true

      t.datetime :alerted_at
      t.datetime :resolved_at

      t.timestamps
    end

    add_index :low_stock_alerts,
              :product_id,
              unique: true,
              where: "resolved_at IS NULL",
              name: "index_low_stock_alerts_one_active_per_product"
  end
end