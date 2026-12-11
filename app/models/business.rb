class Business < ApplicationRecord
  belongs_to :user
  has_one_attached :logo
  has_many :sales, dependent: :restrict_with_error
  has_many :categories, dependent: :destroy
  has_many :products, dependent: :restrict_with_error
  BUSINESS_TYPES = [
    "Retail",
    "Supermarket",
    "Hardware",
    "Wholesale",
    "Restaurant",
    "Pharmacy",
    "Other"
  ].freeze

  validates :name, presence: true
  validates :business_type, presence: true,
                   inclusion: { in: BUSINESS_TYPES }

  validates :email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true
end