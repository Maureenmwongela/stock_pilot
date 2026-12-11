class CreateSales < ActiveRecord::Migration[7.1]
  def change
    create_table :sales do |t|
      t.references :business, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.string :receipt_number, null: false
      t.decimal :subtotal, precision: 12, scale: 2, null: false, default: 0
      t.decimal :discount_amount, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_amount, precision: 12, scale: 2, null: false, default: 0
      t.datetime :sold_at, null: false
      t.string :status, null: false, default: "unpaid"

      t.timestamps
    end

    add_index :sales, :receipt_number, unique: true

    add_check_constraint :sales,
      "subtotal >= 0 AND discount_amount >= 0 AND total_amount >= 0",
      name: "sales_amounts_nonnegative"

    add_check_constraint :sales,
      "discount_amount <= subtotal",
      name: "sales_discount_within_subtotal"

    add_check_constraint :sales,
      "status IN ('completed', 'partially_paid', 'unpaid', 'cancelled')",
      name: "sales_valid_status"
  end
end