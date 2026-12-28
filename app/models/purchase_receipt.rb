class PurchaseReceipt < ApplicationRecord
  belongs_to :purchase
  belongs_to :user

  has_many :purchase_receipt_items,
           dependent: :restrict_with_error

  validates :receipt_number,
            presence: true,
            uniqueness: true

  validates :received_at, presence: true

  validate :purchase_can_receive_goods
  validate :user_belongs_to_purchase_business

  private

  def purchase_can_receive_goods
    return if purchase.nil?
    return if %w[ordered partially_received].include?(purchase.status)

    errors.add(
      :purchase,
      "must be ordered and not fully received or cancelled"
    )
  end

  def user_belongs_to_purchase_business
    return if purchase.nil? || user.nil?
    return if purchase.business.user_id == user_id

    errors.add(:user, "must belong to the purchase's business")
  end
end