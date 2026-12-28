
class CreateSupplierPayments < ActiveRecord::Migration[7.1]
  def change
    create_table :supplier_payments do |t|
      t.references :purchase, null: false, foreign_key: { on_delete: :restrict }
      t.references :user, null: false, foreign_key: { on_delete: :restrict }

      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :payment_method, null: false
      t.string :reference
      t.datetime :paid_at, null: false
      t.text :notes

      t.timestamps
    end

    add_index :supplier_payments, [:purchase_id, :paid_at]

    add_check_constraint :supplier_payments,
                         "amount > 0",
                         name: "supplier_payments_amount_positive"

    add_check_constraint :supplier_payments,
                         "payment_method IN ('cash', 'mpesa', 'card', 'bank_transfer', 'other')",
                         name: "supplier_payments_method_valid"
  end
end
