class LowStockAlert < ApplicationRecord
    belongs_to :product
    belongs_to :business
  
    validate :business_matches_product
  
    private
  
    def business_matches_product
      return unless product && business
  
      if product.business_id != business_id
        errors.add(:business, "must match the product's business")
      end
    end
  end