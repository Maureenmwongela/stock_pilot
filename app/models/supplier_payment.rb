
class SupplierPayment < ApplicationRecord
  PAYMENT_METHODS = %w[
    cash
    mpesa
    card
    bank_transfer
    other
  ].freeze

  belongs_to :purchase
  belongs_to :user

  validates :amount,
            numericality: { greater_than: 0 }

  validates :payment_method,
            presence: true,
            inclusion: { in: PAYMENT_METHODS }

  validates :paid_at, presence: true

  validate :user_belongs_to_purchase_business
  validate :payment_does_not_exceed_balance
  validate :purchase_is_not_cancelled


  private

  def user_belongs_to_purchase_business
    return if purchase.nil? || user.nil?
    return if purchase.business.user_id == user_id

    errors.add(:user, "must belong to the purchase's business")
  end

  def payment_does_not_exceed_balance
    return if purchase.nil? || amount.nil?
    return unless amount > 0

    if amount > purchase.balance_due
      errors.add(:amount, "cannot exceed the outstanding purchase balance")
    end
  end

  def purchase_is_not_cancelled
    return if purchase.nil?
    return unless purchase.cancelled?

    errors.add(:purchase, "cannot accept payments when cancelled")
  end
end
