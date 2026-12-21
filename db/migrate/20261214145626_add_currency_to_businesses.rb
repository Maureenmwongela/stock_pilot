
class AddCurrencyToBusinesses < ActiveRecord::Migration[7.1]
  def change
    add_column :businesses, :currency, :string, null: false, default: "KES"
  end
end
