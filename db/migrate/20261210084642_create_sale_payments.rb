class CreateSalePayments < ActiveRecord::Migration[7.1]
  def change
    create_table :sale_payments do |t|
      t.references :sale, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :payment_method, null: false
      t.string :reference
      t.datetime :paid_at, null: false

      t.timestamps
    end

    add_check_constraint :sale_payments,
      "amount > 0",
      name: "sale_payments_amount_positive"

    add_check_constraint :sale_payments,
      "payment_method IN ('cash', 'mpesa', 'card', 'bank_transfer', 'other')",
      name: "sale_payments_valid_method"

    add_index :sale_payments, [:sale_id, :paid_at]
  end
end