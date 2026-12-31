class AddDailySummarySentAtToBusinesses < ActiveRecord::Migration[7.1]
  def change
    add_column :businesses, :daily_summary_sent_at, :datetime
  end
end
