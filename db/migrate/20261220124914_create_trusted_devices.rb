class CreateTrustedDevices < ActiveRecord::Migration[7.1]
  def change
    create_table :trusted_devices do |t|
      t.references :user, null: false, foreign_key: true

      t.string :token_digest, null: false
      t.string :name, null: false

      t.datetime :last_used_at
      t.datetime :expires_at, null: false
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :trusted_devices, :token_digest, unique: true
    add_index :trusted_devices, [:user_id, :revoked_at]
    add_check_constraint :trusted_devices,
                         "length(token_digest) = 64",
                         name: "trusted_devices_token_digest_length"
  end
end