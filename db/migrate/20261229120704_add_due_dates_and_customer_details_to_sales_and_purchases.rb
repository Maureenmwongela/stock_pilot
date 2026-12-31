
class AddDueDatesAndCustomerDetailsToSalesAndPurchases < ActiveRecord::Migration[7.1]
  def change
    add_column :sales, :due_date, :date
    add_column :sales, :customer_name, :string
    add_column :sales, :customer_email, :string
    add_column :sales, :customer_phone, :string

    add_column :purchases, :due_date, :date

    add_index :sales, :due_date
    add_index :purchases, :due_date
  end
end
