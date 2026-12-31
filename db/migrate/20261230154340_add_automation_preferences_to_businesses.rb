class AddAutomationPreferencesToBusinesses < ActiveRecord::Migration[7.1]
  def change
    add_column :businesses, :low_stock_alerts_enabled, :boolean, default: true, null: false
    add_column :businesses, :customer_payment_reminders_enabled, :boolean, default: true, null: false
    add_column :businesses, :supplier_payment_reminders_enabled, :boolean, default: true, null: false
    add_column :businesses, :overdue_summaries_enabled, :boolean, default: true, null: false
    add_column :businesses, :daily_summaries_enabled, :boolean, default: true, null: false
  end
end