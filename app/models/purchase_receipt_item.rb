class PurchaseReceiptItem < ApplicationRecord
  belongs_to :purchase_receipt
  belongs_to :purchase_item

  validates :quantity_received,
            numericality: {
              only_integer: true,
              greater_than: 0
            }

  validates :purchase_item_id,
            uniqueness: { scope: :purchase_receipt_id }

  validate :purchase_item_belongs_to_receipt_purchase
  validate :received_quantity_must_not_exceed_ordered_quantity

  private

  def purchase_item_belongs_to_receipt_purchase
    return if purchase_receipt.nil? || purchase_item.nil?

    return if purchase_receipt.purchase_id == purchase_item.purchase_id

    errors.add(
      :purchase_item,
      "must belong to the receipt's purchase"
    )
  end

  def received_quantity_must_not_exceed_ordered_quantity
    return if purchase_item.nil? || quantity_received.blank?

    existing_items = purchase_item.purchase_receipt_items
    existing_items = existing_items.where.not(id: id) if persisted?

    already_received = existing_items.sum(:quantity_received)

    return if already_received + quantity_received <= purchase_item.quantity

    errors.add(
      :quantity_received,
      "cannot exceed the remaining ordered quantity"
    )
  end
end