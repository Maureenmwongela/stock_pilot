class StockMovement < ApplicationRecord
    belongs_to :product
    belongs_to :user, optional: true
  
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
  
    private
  
    def quantity_balance_is_consistent
      return if quantity_before.nil? ||
                quantity_after.nil? ||
                quantity_change.nil?
  
      unless quantity_after == quantity_before + quantity_change
        errors.add(:quantity_after, "must match the stock movement calculation")
      end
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
  end