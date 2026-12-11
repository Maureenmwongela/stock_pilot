class AddSaleItemToStockMovements < ActiveRecord::Migration[7.1]
  def change
    add_reference :stock_movements,
                  :sale_item,
                  null: true,
                  index: { unique: true },
                  foreign_key: { on_delete: :restrict }
  end
end