class AddContactVerificationToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :phone_number, :string
    add_column :users, :email_verified_at, :datetime
    add_column :users, :phone_verified_at, :datetime
  end
end
