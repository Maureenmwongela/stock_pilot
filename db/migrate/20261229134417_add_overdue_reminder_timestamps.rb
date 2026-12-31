class AddOverdueReminderTimestamps < ActiveRecord::Migration[7.1]
  def change
    add_column :sales, :customer_reminded_at, :datetime
    add_column :purchases, :supplier_reminded_at, :datetime
    add_column :businesses, :overdue_summary_sent_at, :datetime
  end
end