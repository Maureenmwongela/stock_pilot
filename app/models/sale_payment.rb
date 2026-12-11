class SalePayment < ApplicationRecord
  belongs_to :sale
  belongs_to :user

  PAYMENT_METHODS = %w[
    cash
    mpesa
    card
    bank_transfer
    other
  ].freeze

  validates :amount,
            numericality: { greater_than: 0 }

  validates :payment_method,
            presence: true,
            inclusion: { in: PAYMENT_METHODS }

  validates :paid_at, presence: true

  validate :payment_does_not_exceed_outstanding_balance
  validate :user_belongs_to_sale_business
  validate :sale_must_not_be_cancelled

  private

  def payment_does_not_exceed_outstanding_balance
    return if sale.blank? || amount.blank? || amount <= 0

    previous_payments = sale.sale_payments
      .where.not(id: id)
      .sum(:amount)

    if previous_payments + amount > sale.total_amount
      errors.add(:amount, "cannot exceed the outstanding sale balance")
    end
  end

  def user_belongs_to_sale_business
    return if user.blank? || sale.blank?
    return if sale.business.user_id == user.id

    errors.add(:user, "must own the business associated with this sale")
  end
  def sale_must_not_be_cancelled
    return if sale.blank?
    return unless sale.cancelled?

    errors.add(:sale, "is cancelled and cannot receive payments")
  end
end
