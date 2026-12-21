
class CreateOrders < ActiveRecord::Migration[7.1]
  def change
    create_table :orders do |t|
      t.references :business,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.references :user,
                   null: false,
                   foreign_key: { on_delete: :restrict }

                   t.references :sale,
                   null: true,
                   index: false,
                   foreign_key: { on_delete: :restrict }
      t.string :order_number, null: false
      t.string :customer_name, null: false
      t.string :customer_phone
      t.string :customer_email

      t.string :status, null: false, default: "pending"

      t.datetime :expected_at
      t.text :notes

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

      t.timestamps
    end

    add_index :orders, :order_number, unique: true
    add_index :orders, [:business_id, :status]
    add_index :orders, [:business_id, :created_at]
    add_index :orders, :sale_id,
    unique: true,
    where: "sale_id IS NOT NULL"
    add_check_constraint :orders,
      "status IN ('pending', 'confirmed', 'in_progress', 'ready', 'completed', 'cancelled')",
      name: "orders_valid_status"

    add_check_constraint :orders,
      "subtotal >= 0 AND discount_amount >= 0 AND total_amount >= 0",
      name: "orders_amounts_nonnegative"

    add_check_constraint :orders,
      "discount_amount <= subtotal",
      name: "orders_discount_within_subtotal"

    add_check_constraint :orders,
      "total_amount = subtotal - discount_amount",
      name: "orders_total_consistency"

    add_check_constraint :orders,
      "sale_id IS NULL OR status = 'completed'",
      name: "orders_sale_requires_completed_status"
  end
end
