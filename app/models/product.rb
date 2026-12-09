class Product < ApplicationRecord
  belongs_to :business
  belongs_to :category

  validates :name, presence: true
  validates :sku, presence: true,
                  uniqueness: { scope: :business_id, case_sensitive: false }

  validates :cost_price, numericality: { greater_than_or_equal_to: 0 }
  validates :selling_price, numericality: { greater_than_or_equal_to: 0 }

  validates :quantity, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 0
  }

  validates :low_stock_threshold, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 0
  }

  validate :category_belongs_to_business

  private

  def category_belongs_to_business
    return if category.blank? || business.blank?
    return if category.business_id == business_id

    errors.add(:category, "must belong to the selected business")
  end
end