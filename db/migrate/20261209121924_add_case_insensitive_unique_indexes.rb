
class AddCaseInsensitiveUniqueIndexes < ActiveRecord::Migration[7.1]
  def change
    add_index :users, "LOWER(email)",
              unique: true,
              name: "index_users_on_lower_email"

    add_index :categories, "business_id, LOWER(name)",
              unique: true,
              name: "index_categories_on_business_and_lower_name"

    add_index :products, "business_id, LOWER(sku)",
              unique: true,
              name: "index_products_on_business_and_lower_sku"
  end
end
