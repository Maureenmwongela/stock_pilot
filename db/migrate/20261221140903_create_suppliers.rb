
class CreateSuppliers < ActiveRecord::Migration[7.1]
  def change
    create_table :suppliers do |t|
      t.references :business,
                   null: false,
                   foreign_key: { on_delete: :restrict }

      t.string :name, null: false
      t.string :contact_person
      t.string :phone
      t.string :email
      t.text :address
      t.text :notes
      t.datetime :archived_at

      t.timestamps
    end

    add_index :suppliers,
              "business_id, lower(name)",
              unique: true,
              name: "index_suppliers_on_business_and_lower_name"
  end
end
