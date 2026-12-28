
class CreateExpenses < ActiveRecord::Migration[7.1]
  def change
    create_table :expenses do |t|
      t.references :business, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.string :title, null: false
      t.string :category, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.date :expense_date, null: false
      t.text :description

      t.timestamps
    end

    add_index :expenses, [:business_id, :expense_date]
    add_index :expenses, [:business_id, :category]
  end
end
