class CreatePurchaseReceiptItems < ActiveRecord::Migration[7.1]
  def change
    create_table :purchase_receipt_items do |t|
      t.references :purchase_receipt,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :purchase_item,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.integer :quantity_received, null: false

      t.timestamps
    end

    add_index :purchase_receipt_items,
              [:purchase_receipt_id, :purchase_item_id],
              unique: true,
              name: "index_receipt_items_on_receipt_and_purchase_item"

    add_check_constraint :purchase_receipt_items,
      "quantity_received > 0",
      name: "purchase_receipt_items_quantity_positive"
  end
end