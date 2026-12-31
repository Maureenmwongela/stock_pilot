
class Business < ApplicationRecord
  belongs_to :user
  AUTOMATION_SETTINGS = %i[
    low_stock_alerts_enabled
    customer_payment_reminders_enabled
    supplier_payment_reminders_enabled
    overdue_summaries_enabled
    daily_summaries_enabled
  ].freeze
  has_one_attached :logo

  has_many :sales, dependent: :restrict_with_error
  has_many :orders, dependent: :restrict_with_error
  has_many :categories, dependent: :destroy
  has_many :products, dependent: :restrict_with_error
  has_many :suppliers, dependent: :restrict_with_error
  has_many :purchases, dependent: :restrict_with_error
  has_many :expenses, dependent: :restrict_with_error
  has_many :low_stock_alerts, dependent: :restrict_with_error
  BUSINESS_TYPES = [
    "Retail",
    "Supermarket",
    "Hardware",
    "Wholesale",
    "Restaurant",
    "Pharmacy",
    "Other"
  ].freeze

  CURRENCIES = {
    "KES" => "Kenyan Shilling (KES)",
    "USD" => "US Dollar (USD)",
    "GBP" => "British Pound (GBP)",
    "EUR" => "Euro (EUR)",
    "TZS" => "Tanzanian Shilling (TZS)",
    "UGX" => "Ugandan Shilling (UGX)",
    "ZAR" => "South African Rand (ZAR)",
    "NGN" => "Nigerian Naira (NGN)"
  }.freeze

  validates :name, presence: true

  validates :business_type,
            presence: true,
            inclusion: { in: BUSINESS_TYPES }

  validates :email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true

  validates :currency,
            presence: true,
            inclusion: { in: CURRENCIES.keys }
end
