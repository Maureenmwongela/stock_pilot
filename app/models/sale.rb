
class Sale < ApplicationRecord
  belongs_to :business
  belongs_to :user

  has_one :order, dependent: :restrict_with_error
  has_one_attached :receipt

  has_many :sale_items, dependent: :restrict_with_error
  has_many :sale_payments, dependent: :restrict_with_error

  STATUSES = %w[
    completed
    partially_paid
    unpaid
    cancelled
  ].freeze

  validates :receipt_number, presence: true, uniqueness: true

  validates :subtotal,
            :discount_amount,
            :total_amount,
            numericality: { greater_than_or_equal_to: 0 }

  validates :sold_at, presence: true

  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  validates :customer_email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true

  validate :discount_does_not_exceed_subtotal
  validate :total_matches_subtotal
  validate :user_owns_sale_business
  validate :cannot_add_payments_when_cancelled

  scope :overdue, -> {
    where(status: %w[unpaid partially_paid])
      .where("due_date < ?", Date.current)
      .where(
        "sales.total_amount > COALESCE(
          (SELECT SUM(sale_payments.amount)
           FROM sale_payments
           WHERE sale_payments.sale_id = sales.id), 0
        )"
      )
  }

  def amount_paid
    sale_payments.sum(:amount)
  end

  def balance_due
    [total_amount - amount_paid, 0].max
  end

  def overdue?
    %w[unpaid partially_paid].include?(status) &&
      due_date.present? &&
      due_date < Date.current &&
      balance_due.positive?
  end

  def refresh_payment_status!
    return if cancelled?

    new_status =
      if balance_due.zero?
        "completed"
      elsif amount_paid.positive?
        "partially_paid"
      else
        "unpaid"
      end

    update!(status: new_status)
  end

  def cancelled?
    status == "cancelled"
  end

  private

  def discount_does_not_exceed_subtotal
    return if subtotal.nil? || discount_amount.nil?
    return if discount_amount <= subtotal

    errors.add(:discount_amount, "cannot exceed the subtotal")
  end

  def total_matches_subtotal
    return if subtotal.nil? || discount_amount.nil? || total_amount.nil?
    return if total_amount == subtotal - discount_amount

    errors.add(:total_amount, "must equal subtotal minus discount")
  end

  def user_owns_sale_business
    return if user.blank? || business.blank?
    return if business.user_id == user.id

    errors.add(:user, "must own the business associated with this sale")
  end

  def cannot_add_payments_when_cancelled
    return unless cancelled?
    return unless sale_payments.any?

    errors.add(:base, "Cancelled sales cannot have payments")
  end
end
