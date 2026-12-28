
class CreatePurchases < ActiveRecord::Migration[7.1]
  def change
    create_table :purchases do |t|
      t.references :business,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :supplier,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :user,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.string :purchase_number, null: false

      t.string :status, null: false, default: "draft"
      t.string :payment_status, null: false, default: "unpaid"

      t.datetime :expected_at
      t.datetime :received_at

      t.decimal :subtotal,
                precision: 12,
                scale: 2,
                null: false,
                default: 0

      t.decimal :discount_amount,
                precision: 12,
                scale: 2,
                null: false,
                default: 0

      t.decimal :total_amount,
                precision: 12,
                scale: 2,
                null: false,
                default: 0

      t.text :notes

      t.timestamps
    end

    add_index :purchases, :purchase_number, unique: true
    add_index :purchases, [:business_id, :status]
    add_index :purchases, [:business_id, :payment_status]
    add_index :purchases, [:business_id, :created_at]

    add_check_constraint :purchases,
      "status IN ('draft', 'ordered', 'partially_received', 'received', 'cancelled')",
      name: "purchases_valid_status"

    add_check_constraint :purchases,
      "payment_status IN ('unpaid', 'partially_paid', 'paid')",
      name: "purchases_valid_payment_status"

    add_check_constraint :purchases,
      "subtotal >= 0 AND discount_amount >= 0 AND total_amount >= 0",
      name: "purchases_amounts_nonnegative"

    add_check_constraint :purchases,
      "discount_amount <= subtotal",
      name: "purchases_discount_within_subtotal"

    add_check_constraint :purchases,
      "total_amount = subtotal - discount_amount",
      name: "purchases_total_consistency"
  end
end
