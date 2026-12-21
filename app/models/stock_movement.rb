class StockMovement < ApplicationRecord
  belongs_to :product
  belongs_to :user, optional: true
  belongs_to :sale_item, optional: true

  MOVEMENT_TYPES = %w[
    opening_stock
    received
    sold
    damaged
    adjustment
  ].freeze

  validates :movement_type,
            presence: true,
            inclusion: { in: MOVEMENT_TYPES }

  validates :quantity_change,
            numericality: { only_integer: true }

  validates :quantity_before,
            :quantity_after,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  validate :quantity_balance_is_consistent
  validate :movement_direction_is_valid
  validate :sale_item_matches_sold_movement
  validate :user_owns_product_business

  private

  def quantity_balance_is_consistent
    return if quantity_before.nil? ||
              quantity_after.nil? ||
              quantity_change.nil?

    unless quantity_after == quantity_before + quantity_change
      errors.add(:quantity_after, "must match the stock movement calculation")
    end
  end

  def user_owns_product_business
    return if user.blank? || product.blank? || product.business.blank?
    return if product.business.user_id == user.id

    errors.add(:user, "must own the business associated with this product")
  end

  def movement_direction_is_valid
    case movement_type
    when "opening_stock"
      unless quantity_before == 0 && quantity_change >= 0
        errors.add(:base, "Opening stock must start from zero and cannot be negative")
      end
    when "received"
      errors.add(:quantity_change, "must be positive") unless quantity_change&.positive?
    when "sold", "damaged"
      errors.add(:quantity_change, "must be negative") unless quantity_change&.negative?
    when "adjustment"
      errors.add(:quantity_change, "cannot be zero") if quantity_change == 0
    end
  end

  def sale_item_matches_sold_movement
    return if sale_item.blank?

    unless sale_item.product_id == product_id
      errors.add(:product, "must match the sale item's product")
    end

    unless movement_type == "sold"
      errors.add(:movement_type, "must be sold for a sale item")
    end

    unless quantity_change == -sale_item.quantity
      errors.add(:quantity_change, "must match the sale item's quantity")
    end
  end
end