class AddExpectedAtToOrders < ActiveRecord::Migration[7.1]
  def change
    add_column :orders, :expected_at, :datetime, if_not_exists: true
  end
end