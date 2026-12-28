class AddArchivedAtToExpenses < ActiveRecord::Migration[7.1]
  def change
    add_column :expenses, :archived_at, :datetime
    add_index :expenses, :archived_at
  end
end