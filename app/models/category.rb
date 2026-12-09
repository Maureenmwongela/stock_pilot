class Category < ApplicationRecord
  belongs_to :business
  has_many :products, dependent: :restrict_with_error

  validates :name, presence: true,
                   uniqueness: { scope: :business_id, case_sensitive: false }
end