class SaleItem < ApplicationRecord
  belongs_to :sale
  belongs_to :product

  has_one :stock_movement, dependent: :restrict_with_error

  validates :quantity,
            numericality: { only_integer: true, greater_than: 0 }

  validates :unit_price,
            :total_price,
            numericality: { greater_than_or_equal_to: 0 }

  validate :product_belongs_to_sale_business
  validate :total_matches_quantity_and_price
  validate :product_must_be_active

  private

  def product_belongs_to_sale_business
    return if product.blank? || sale.blank?
    return if product.business_id == sale.business_id

    errors.add(:product, "must belong to the same business as the sale")
  end

  def total_matches_quantity_and_price
    return if quantity.nil? || unit_price.nil? || total_price.nil?
    return if total_price == quantity * unit_price

    errors.add(:total_price, "must equal quantity multiplied by unit price")
  end
  def product_must_be_active
    return if product.blank?
    return if product.archived_at.nil?

    errors.add(:product, "is archived and cannot be sold")
  end
end
