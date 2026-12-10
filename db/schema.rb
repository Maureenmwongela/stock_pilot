# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_12_10_060247) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "businesses", force: :cascade do |t|
    t.string "name", null: false
    t.string "business_type", null: false
    t.string "phone"
    t.string "email"
    t.text "address"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_businesses_on_user_id"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "business_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "business_id, lower((name)::text)", name: "index_categories_on_business_and_lower_name", unique: true
    t.index ["business_id"], name: "index_categories_on_business_id"
  end

  create_table "products", force: :cascade do |t|
    t.string "name", null: false
    t.string "sku", null: false
    t.text "description"
    t.decimal "cost_price", null: false
    t.decimal "selling_price", null: false
    t.integer "quantity", null: false
    t.integer "low_stock_threshold", null: false
    t.bigint "business_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "archived_at"
    t.index "business_id, lower((sku)::text)", name: "index_products_on_business_and_lower_sku", unique: true
    t.index ["business_id"], name: "index_products_on_business_id"
    t.index ["category_id"], name: "index_products_on_category_id"
    t.check_constraint "cost_price >= 0::numeric", name: "products_cost_price_nonnegative"
    t.check_constraint "low_stock_threshold >= 0", name: "products_low_stock_threshold_nonnegative"
    t.check_constraint "quantity >= 0", name: "products_quantity_nonnegative"
    t.check_constraint "selling_price >= 0::numeric", name: "products_selling_price_nonnegative"
  end

  create_table "stock_movements", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "user_id"
    t.string "movement_type", null: false
    t.integer "quantity_change", null: false
    t.integer "quantity_before", null: false
    t.integer "quantity_after", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id", "created_at"], name: "index_stock_movements_on_product_id_and_created_at"
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.index ["product_id"], name: "index_stock_movements_unique_opening_stock", unique: true, where: "((movement_type)::text = 'opening_stock'::text)"
    t.index ["user_id"], name: "index_stock_movements_on_user_id"
    t.check_constraint "movement_type::text = 'opening_stock'::text AND quantity_before = 0 AND quantity_change >= 0 OR movement_type::text = 'received'::text AND quantity_change > 0 OR (movement_type::text = ANY (ARRAY['sold'::character varying, 'damaged'::character varying]::text[])) AND quantity_change < 0 OR movement_type::text = 'adjustment'::text AND quantity_change <> 0", name: "stock_movements_valid_direction"
    t.check_constraint "movement_type::text = ANY (ARRAY['opening_stock'::character varying, 'received'::character varying, 'sold'::character varying, 'damaged'::character varying, 'adjustment'::character varying]::text[])", name: "stock_movements_valid_type"
    t.check_constraint "quantity_after = (quantity_before + quantity_change)", name: "stock_movements_balance_consistency"
    t.check_constraint "quantity_before >= 0 AND quantity_after >= 0", name: "stock_movements_nonnegative_balances"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
  end

  add_foreign_key "businesses", "users"
  add_foreign_key "categories", "businesses"
  add_foreign_key "products", "businesses"
  add_foreign_key "products", "categories"
  add_foreign_key "stock_movements", "products"
  add_foreign_key "stock_movements", "users", on_delete: :nullify
end
