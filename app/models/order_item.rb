class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product

  validates :product_name, presence: true

  validates :quantity,
            numericality: { only_integer: true, greater_than: 0 }

  validates :unit_price,
            :total_price,
            numericality: { greater_than_or_equal_to: 0 }

  validate :product_belongs_to_order_business
  validate :total_matches_quantity_and_price
  validate :cannot_modify_fulfilled_order_item, on: [:update, :destroy]
  validate :cannot_modify_fulfilled_order_item, on: :update
  before_destroy :prevent_destroy_if_order_fulfilled
  private

  def product_belongs_to_order_business
    return if order.nil? || product.nil?
    return if product.business_id == order.business_id

    errors.add(:product, "must belong to the order's business")
  end

  def total_matches_quantity_and_price
    return if quantity.nil? || unit_price.nil? || total_price.nil?
    return if total_price == quantity * unit_price

    errors.add(:total_price, "must equal quantity multiplied by unit price")
  end
  def cannot_modify_fulfilled_order_item
    return unless order&.sale_id.present?

    errors.add(:base, "Items belonging to a fulfilled order cannot be modified.")
  end
  def cannot_modify_fulfilled_order_item
    return unless order&.sale_id.present?

    errors.add(:base, "Items belonging to a fulfilled order cannot be modified.")
  end

  def prevent_destroy_if_order_fulfilled
    return unless order&.sale_id.present?

    errors.add(:base, "Items belonging to a fulfilled order cannot be deleted.")
    throw :abort
  end
end