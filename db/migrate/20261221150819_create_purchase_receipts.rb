class CreatePurchaseReceipts < ActiveRecord::Migration[7.1]
  def change
    create_table :purchase_receipts do |t|
      t.references :purchase,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :user,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.string :receipt_number, null: false
      t.datetime :received_at, null: false
      t.string :delivery_reference
      t.text :notes

      t.timestamps
    end

    add_index :purchase_receipts, :receipt_number, unique: true

    add_index :purchase_receipts,
              [:purchase_id, :received_at]

  end
end