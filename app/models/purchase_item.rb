class PurchaseItem < ApplicationRecord
  belongs_to :purchase
  belongs_to :product
  has_many :purchase_receipt_items, dependent: :restrict_with_error
  validates :product_name, presence: true

  validates :quantity,
            numericality: { only_integer: true, greater_than: 0 }

  validates :unit_cost,
            :total_cost,
            numericality: { greater_than_or_equal_to: 0 }

  validates :product_id,
            uniqueness: { scope: :purchase_id }

  validate :product_belongs_to_purchase_business
  validate :total_matches_quantity_and_cost
  validate :cannot_modify_received_purchase_item, on: [:update, :destroy]

  before_destroy :prevent_destroy_if_purchase_received

  private

  def product_belongs_to_purchase_business
    return if purchase.nil? || product.nil?
    return if product.business_id == purchase.business_id

    errors.add(:product, "must belong to the purchase's business")
  end

  def total_matches_quantity_and_cost
    return if quantity.nil? || unit_cost.nil? || total_cost.nil?
    return if total_cost == quantity * unit_cost

    errors.add(
      :total_cost,
      "must equal quantity multiplied by unit cost"
    )
  end

  def cannot_modify_received_purchase_item
    return unless purchase&.received? || purchase&.partially_received?

    errors.add(
      :base,
      "Items belonging to a received purchase cannot be modified."
    )
  end

  def prevent_destroy_if_purchase_received
    return unless purchase&.received? || purchase&.partially_received?

    errors.add(
      :base,
      "Items belonging to a received purchase cannot be deleted."
    )
    throw :abort
  end
end