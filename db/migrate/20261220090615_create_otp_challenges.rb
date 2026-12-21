
class CreateOtpChallenges < ActiveRecord::Migration[7.1]
  def change
    create_table :otp_challenges do |t|
      t.references :user, null: false, foreign_key: true

      t.string :purpose, null: false
      t.string :delivery_method, null: false
      t.string :code_digest, null: false
      t.datetime :expires_at, null: false
      t.integer :attempts, null: false, default: 0
      t.datetime :consumed_at

      t.timestamps
    end

    add_index :otp_challenges, [:user_id, :purpose]
  end
end
