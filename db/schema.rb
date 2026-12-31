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

ActiveRecord::Schema[7.1].define(version: 2026_12_30_154340) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "businesses", force: :cascade do |t|
    t.string "name", null: false
    t.string "business_type", null: false
    t.string "phone"
    t.string "email"
    t.text "address"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "currency", default: "KES", null: false
    t.datetime "overdue_summary_sent_at"
    t.datetime "daily_summary_sent_at"
    t.boolean "low_stock_alerts_enabled", default: true, null: false
    t.boolean "customer_payment_reminders_enabled", default: true, null: false
    t.boolean "supplier_payment_reminders_enabled", default: true, null: false
    t.boolean "overdue_summaries_enabled", default: true, null: false
    t.boolean "daily_summaries_enabled", default: true, null: false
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

  create_table "expenses", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.string "category", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.date "expense_date", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "archived_at"
    t.index ["archived_at"], name: "index_expenses_on_archived_at"
    t.index ["business_id", "category"], name: "index_expenses_on_business_id_and_category"
    t.index ["business_id", "expense_date"], name: "index_expenses_on_business_id_and_expense_date"
    t.index ["business_id"], name: "index_expenses_on_business_id"
    t.index ["user_id"], name: "index_expenses_on_user_id"
    t.check_constraint "amount > 0::numeric", name: "expenses_amount_positive"
    t.check_constraint "category::text = ANY (ARRAY['rent'::character varying, 'salaries'::character varying, 'utilities'::character varying, 'transport'::character varying, 'marketing'::character varying, 'maintenance'::character varying, 'supplies'::character varying, 'taxes'::character varying, 'insurance'::character varying, 'other'::character varying]::text[])", name: "expenses_category_valid"
  end

  create_table "low_stock_alerts", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "business_id", null: false
    t.datetime "alerted_at"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id"], name: "index_low_stock_alerts_on_business_id"
    t.index ["product_id"], name: "index_low_stock_alerts_one_active_per_product", unique: true, where: "(resolved_at IS NULL)"
  end

  create_table "order_items", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.bigint "product_id", null: false
    t.string "product_name", null: false
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "total_price", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id", "product_id"], name: "index_order_items_on_order_id_and_product_id", unique: true
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.check_constraint "quantity > 0", name: "order_items_positive_quantity"
    t.check_constraint "total_price = (quantity::numeric * unit_price)", name: "order_items_total_consistency"
    t.check_constraint "unit_price >= 0::numeric AND total_price >= 0::numeric", name: "order_items_nonnegative_prices"
  end

  create_table "orders", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "user_id", null: false
    t.bigint "sale_id"
    t.string "order_number", null: false
    t.string "customer_name", null: false
    t.string "customer_phone"
    t.string "customer_email"
    t.string "status", default: "pending", null: false
    t.datetime "expected_at"
    t.text "notes"
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "due_date"
    t.index ["business_id", "created_at"], name: "index_orders_on_business_id_and_created_at"
    t.index ["business_id", "status"], name: "index_orders_on_business_id_and_status"
    t.index ["business_id"], name: "index_orders_on_business_id"
    t.index ["order_number"], name: "index_orders_on_order_number", unique: true
    t.index ["sale_id"], name: "index_orders_on_sale_id", unique: true, where: "(sale_id IS NOT NULL)"
    t.index ["user_id"], name: "index_orders_on_user_id"
    t.check_constraint "discount_amount <= subtotal", name: "orders_discount_within_subtotal"
    t.check_constraint "sale_id IS NULL OR status::text = 'completed'::text", name: "orders_sale_requires_completed_status"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'confirmed'::character varying::text, 'in_progress'::character varying::text, 'ready'::character varying::text, 'completed'::character varying::text, 'cancelled'::character varying::text])", name: "orders_valid_status"
    t.check_constraint "subtotal >= 0::numeric AND discount_amount >= 0::numeric AND total_amount >= 0::numeric", name: "orders_amounts_nonnegative"
    t.check_constraint "total_amount = (subtotal - discount_amount)", name: "orders_total_consistency"
  end

  create_table "otp_challenges", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "purpose", null: false
    t.string "delivery_method", null: false
    t.string "code_digest", null: false
    t.datetime "expires_at", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "consumed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "purpose"], name: "index_otp_challenges_on_user_id_and_purpose"
    t.index ["user_id"], name: "index_otp_challenges_on_user_id"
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

  create_table "purchase_items", force: :cascade do |t|
    t.bigint "purchase_id", null: false
    t.bigint "product_id", null: false
    t.string "product_name", null: false
    t.string "sku"
    t.integer "quantity", null: false
    t.decimal "unit_cost", precision: 12, scale: 2, null: false
    t.decimal "total_cost", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_purchase_items_on_product_id"
    t.index ["purchase_id", "product_id"], name: "index_purchase_items_on_purchase_and_product", unique: true
    t.index ["purchase_id"], name: "index_purchase_items_on_purchase_id"
    t.check_constraint "quantity > 0", name: "purchase_items_quantity_positive"
    t.check_constraint "total_cost = (quantity::numeric * unit_cost)", name: "purchase_items_total_consistency"
    t.check_constraint "unit_cost >= 0::numeric AND total_cost >= 0::numeric", name: "purchase_items_costs_nonnegative"
  end

  create_table "purchase_receipt_items", force: :cascade do |t|
    t.bigint "purchase_receipt_id", null: false
    t.bigint "purchase_item_id", null: false
    t.integer "quantity_received", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_item_id"], name: "index_purchase_receipt_items_on_purchase_item_id"
    t.index ["purchase_receipt_id", "purchase_item_id"], name: "index_receipt_items_on_receipt_and_purchase_item", unique: true
    t.index ["purchase_receipt_id"], name: "index_purchase_receipt_items_on_purchase_receipt_id"
    t.check_constraint "quantity_received > 0", name: "purchase_receipt_items_quantity_positive"
  end

  create_table "purchase_receipts", force: :cascade do |t|
    t.bigint "purchase_id", null: false
    t.bigint "user_id", null: false
    t.string "receipt_number", null: false
    t.datetime "received_at", null: false
    t.string "delivery_reference"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_id", "received_at"], name: "index_purchase_receipts_on_purchase_id_and_received_at"
    t.index ["purchase_id"], name: "index_purchase_receipts_on_purchase_id"
    t.index ["receipt_number"], name: "index_purchase_receipts_on_receipt_number", unique: true
    t.index ["user_id"], name: "index_purchase_receipts_on_user_id"
  end

  create_table "purchases", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "supplier_id", null: false
    t.bigint "user_id", null: false
    t.string "purchase_number", null: false
    t.string "status", default: "draft", null: false
    t.string "payment_status", default: "unpaid", null: false
    t.datetime "expected_at"
    t.datetime "received_at"
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "due_date"
    t.datetime "supplier_reminded_at"
    t.index ["business_id", "created_at"], name: "index_purchases_on_business_id_and_created_at"
    t.index ["business_id", "payment_status"], name: "index_purchases_on_business_id_and_payment_status"
    t.index ["business_id", "status"], name: "index_purchases_on_business_id_and_status"
    t.index ["business_id"], name: "index_purchases_on_business_id"
    t.index ["due_date"], name: "index_purchases_on_due_date"
    t.index ["purchase_number"], name: "index_purchases_on_purchase_number", unique: true
    t.index ["supplier_id"], name: "index_purchases_on_supplier_id"
    t.index ["user_id"], name: "index_purchases_on_user_id"
    t.check_constraint "discount_amount <= subtotal", name: "purchases_discount_within_subtotal"
    t.check_constraint "payment_status::text = ANY (ARRAY['unpaid'::character varying, 'partially_paid'::character varying, 'paid'::character varying]::text[])", name: "purchases_valid_payment_status"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'ordered'::character varying, 'partially_received'::character varying, 'received'::character varying, 'cancelled'::character varying]::text[])", name: "purchases_valid_status"
    t.check_constraint "subtotal >= 0::numeric AND discount_amount >= 0::numeric AND total_amount >= 0::numeric", name: "purchases_amounts_nonnegative"
    t.check_constraint "total_amount = (subtotal - discount_amount)", name: "purchases_total_consistency"
  end

  create_table "sale_items", force: :cascade do |t|
    t.bigint "sale_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.decimal "total_price", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_sale_items_on_product_id"
    t.index ["sale_id", "product_id"], name: "index_sale_items_on_sale_and_product", unique: true
    t.index ["sale_id"], name: "index_sale_items_on_sale_id"
    t.check_constraint "quantity > 0", name: "sale_items_quantity_positive"
    t.check_constraint "total_price = (quantity::numeric * unit_price)", name: "sale_items_total_consistency"
    t.check_constraint "unit_price >= 0::numeric AND total_price >= 0::numeric", name: "sale_items_prices_nonnegative"
  end

  create_table "sale_payments", force: :cascade do |t|
    t.bigint "sale_id", null: false
    t.bigint "user_id", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "payment_method", null: false
    t.string "reference"
    t.datetime "paid_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sale_id", "paid_at"], name: "index_sale_payments_on_sale_id_and_paid_at"
    t.index ["sale_id"], name: "index_sale_payments_on_sale_id"
    t.index ["user_id"], name: "index_sale_payments_on_user_id"
    t.check_constraint "amount > 0::numeric", name: "sale_payments_amount_positive"
    t.check_constraint "payment_method::text = ANY (ARRAY['cash'::character varying::text, 'mpesa'::character varying::text, 'card'::character varying::text, 'bank_transfer'::character varying::text, 'other'::character varying::text])", name: "sale_payments_valid_method"
  end

  create_table "sales", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "user_id", null: false
    t.string "receipt_number", null: false
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "sold_at", null: false
    t.string "status", default: "unpaid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "due_date"
    t.string "customer_name"
    t.string "customer_email"
    t.string "customer_phone"
    t.datetime "customer_reminded_at"
    t.index ["business_id"], name: "index_sales_on_business_id"
    t.index ["due_date"], name: "index_sales_on_due_date"
    t.index ["receipt_number"], name: "index_sales_on_receipt_number", unique: true
    t.index ["user_id"], name: "index_sales_on_user_id"
    t.check_constraint "discount_amount <= subtotal", name: "sales_discount_within_subtotal"
    t.check_constraint "status::text = ANY (ARRAY['completed'::character varying::text, 'partially_paid'::character varying::text, 'unpaid'::character varying::text, 'cancelled'::character varying::text])", name: "sales_valid_status"
    t.check_constraint "subtotal >= 0::numeric AND discount_amount >= 0::numeric AND total_amount >= 0::numeric", name: "sales_amounts_nonnegative"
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
    t.bigint "sale_item_id"
    t.index ["product_id", "created_at"], name: "index_stock_movements_on_product_id_and_created_at"
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.index ["product_id"], name: "index_stock_movements_unique_opening_stock", unique: true, where: "((movement_type)::text = 'opening_stock'::text)"
    t.index ["sale_item_id"], name: "index_stock_movements_on_sale_item_id", unique: true
    t.index ["user_id"], name: "index_stock_movements_on_user_id"
    t.check_constraint "movement_type::text = 'opening_stock'::text AND quantity_before = 0 AND quantity_change >= 0 OR movement_type::text = 'received'::text AND quantity_change > 0 OR (movement_type::text = ANY (ARRAY['sold'::character varying::text, 'damaged'::character varying::text])) AND quantity_change < 0 OR movement_type::text = 'adjustment'::text AND quantity_change <> 0", name: "stock_movements_valid_direction"
    t.check_constraint "movement_type::text = ANY (ARRAY['opening_stock'::character varying::text, 'received'::character varying::text, 'sold'::character varying::text, 'damaged'::character varying::text, 'adjustment'::character varying::text])", name: "stock_movements_valid_type"
    t.check_constraint "quantity_after = (quantity_before + quantity_change)", name: "stock_movements_balance_consistency"
    t.check_constraint "quantity_before >= 0 AND quantity_after >= 0", name: "stock_movements_nonnegative_balances"
  end

  create_table "supplier_payments", force: :cascade do |t|
    t.bigint "purchase_id", null: false
    t.bigint "user_id", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "payment_method", null: false
    t.string "reference"
    t.datetime "paid_at", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_id", "paid_at"], name: "index_supplier_payments_on_purchase_id_and_paid_at"
    t.index ["purchase_id"], name: "index_supplier_payments_on_purchase_id"
    t.index ["user_id"], name: "index_supplier_payments_on_user_id"
    t.check_constraint "amount > 0::numeric", name: "supplier_payments_amount_positive"
    t.check_constraint "payment_method::text = ANY (ARRAY['cash'::character varying, 'mpesa'::character varying, 'card'::character varying, 'bank_transfer'::character varying, 'other'::character varying]::text[])", name: "supplier_payments_method_valid"
  end

  create_table "suppliers", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.string "name", null: false
    t.string "contact_person"
    t.string "phone"
    t.string "email"
    t.text "address"
    t.text "notes"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "business_id, lower((name)::text)", name: "index_suppliers_on_business_and_lower_name", unique: true
    t.index ["business_id"], name: "index_suppliers_on_business_id"
  end

  create_table "trusted_devices", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token_digest", null: false
    t.string "name", null: false
    t.datetime "last_used_at"
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_trusted_devices_on_token_digest", unique: true
    t.index ["user_id", "revoked_at"], name: "index_trusted_devices_on_user_id_and_revoked_at"
    t.index ["user_id"], name: "index_trusted_devices_on_user_id"
    t.check_constraint "length(token_digest::text) = 64", name: "trusted_devices_token_digest_length"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_number"
    t.datetime "email_verified_at"
    t.datetime "phone_verified_at"
    t.datetime "password_reset_sent_at"
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "businesses", "users"
  add_foreign_key "categories", "businesses"
  add_foreign_key "expenses", "businesses"
  add_foreign_key "expenses", "users"
  add_foreign_key "low_stock_alerts", "businesses"
  add_foreign_key "low_stock_alerts", "products"
  add_foreign_key "order_items", "orders", on_delete: :restrict
  add_foreign_key "order_items", "products", on_delete: :restrict
  add_foreign_key "orders", "businesses", on_delete: :restrict
  add_foreign_key "orders", "sales", on_delete: :restrict
  add_foreign_key "orders", "users", on_delete: :restrict
  add_foreign_key "otp_challenges", "users"
  add_foreign_key "products", "businesses"
  add_foreign_key "products", "categories"
  add_foreign_key "purchase_items", "products", on_delete: :restrict
  add_foreign_key "purchase_items", "purchases", on_delete: :restrict
  add_foreign_key "purchase_receipt_items", "purchase_items", on_delete: :restrict
  add_foreign_key "purchase_receipt_items", "purchase_receipts", on_delete: :restrict
  add_foreign_key "purchase_receipts", "purchases", on_delete: :restrict
  add_foreign_key "purchase_receipts", "users", on_delete: :restrict
  add_foreign_key "purchases", "businesses", on_delete: :restrict
  add_foreign_key "purchases", "suppliers", on_delete: :restrict
  add_foreign_key "purchases", "users", on_delete: :restrict
  add_foreign_key "sale_items", "products"
  add_foreign_key "sale_items", "sales"
  add_foreign_key "sale_payments", "sales"
  add_foreign_key "sale_payments", "users"
  add_foreign_key "sales", "businesses"
  add_foreign_key "sales", "users"
  add_foreign_key "stock_movements", "products"
  add_foreign_key "stock_movements", "sale_items", on_delete: :restrict
  add_foreign_key "stock_movements", "users", on_delete: :nullify
  add_foreign_key "supplier_payments", "purchases", on_delete: :restrict
  add_foreign_key "supplier_payments", "users", on_delete: :restrict
  add_foreign_key "suppliers", "businesses", on_delete: :restrict
  add_foreign_key "trusted_devices", "users"
end
