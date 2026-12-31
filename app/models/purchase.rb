
class Purchase < ApplicationRecord
  DELIVERY_STATUSES = %w[
    draft
    ordered
    partially_received
    received
    cancelled
  ].freeze

  PAYMENT_STATUSES = %w[
    unpaid
    partially_paid
    paid
  ].freeze

  ALLOWED_TRANSITIONS = {
    "draft" => %w[ordered cancelled],
    "ordered" => %w[partially_received received cancelled],
    "partially_received" => %w[received cancelled],
    "received" => [],
    "cancelled" => []
  }.freeze

  belongs_to :business
  belongs_to :supplier
  belongs_to :user

  has_many :purchase_items, dependent: :restrict_with_error
  has_many :purchase_receipts, dependent: :restrict_with_error
  has_many :supplier_payments, dependent: :restrict_with_error

  validates :purchase_number,
            presence: true,
            uniqueness: true

  validates :status,
            presence: true,
            inclusion: { in: DELIVERY_STATUSES }

  validates :payment_status,
            presence: true,
            inclusion: { in: PAYMENT_STATUSES }

  validates :subtotal,
            :discount_amount,
            :total_amount,
            numericality: { greater_than_or_equal_to: 0 }

  validate :discount_does_not_exceed_subtotal
  validate :total_matches_amounts
  validate :supplier_belongs_to_business
  validate :user_belongs_to_business
  validate :status_transition_is_allowed, on: :update
  validate :received_status_requires_receipt, on: :update

  scope :overdue, -> {
    where(payment_status: %w[unpaid partially_paid])
      .where(status: %w[ordered partially_received received])
      .where("due_date < ?", Date.current)
      .where(
        "purchases.total_amount > COALESCE(
          (SELECT SUM(supplier_payments.amount)
           FROM supplier_payments
           WHERE supplier_payments.purchase_id = purchases.id), 0
        )"
      )
  }

  def amount_paid
    supplier_payments.sum(:amount)
  end

  def balance_due
    [total_amount - amount_paid, 0].max
  end

  def overdue?
    %w[ordered partially_received received].include?(status) &&
      !paid? &&
      due_date.present? &&
      due_date < Date.current &&
      balance_due.positive?
  end

  def refresh_payment_status!
    new_status =
      if total_amount.zero? && amount_paid.zero?
        "unpaid"
      elsif amount_paid.zero?
        "unpaid"
      elsif amount_paid >= total_amount
        "paid"
      else
        "partially_paid"
      end

    update!(payment_status: new_status)
  end

  def draft?
    status == "draft"
  end

  def ordered?
    status == "ordered"
  end

  def partially_received?
    status == "partially_received"
  end

  def received?
    status == "received"
  end

  def cancelled?
    status == "cancelled"
  end

  def unpaid?
    payment_status == "unpaid"
  end

  def partially_paid?
    payment_status == "partially_paid"
  end

  def paid?
    payment_status == "paid"
  end

  private

  def discount_does_not_exceed_subtotal
    return if discount_amount.nil? || subtotal.nil?
    return unless discount_amount > subtotal

    errors.add(:discount_amount, "cannot exceed the subtotal")
  end

  def total_matches_amounts
    return if subtotal.nil? || discount_amount.nil? || total_amount.nil?
    return if total_amount == subtotal - discount_amount

    errors.add(:total_amount, "must equal subtotal minus discount")
  end

  def supplier_belongs_to_business
    return if supplier.nil? || business.nil?
    return if supplier.business_id == business_id

    errors.add(:supplier, "must belong to this business")
  end

  def user_belongs_to_business
    return if business.nil? || user.nil?
    return if business.user_id == user_id

    errors.add(:user, "must belong to this business")
  end

  def status_transition_is_allowed
    return unless will_save_change_to_status?

    previous_status = status_in_database
    next_status = status

    return if previous_status == next_status
    return if ALLOWED_TRANSITIONS.fetch(previous_status, []).include?(next_status)

    errors.add(
      :status,
      "cannot change from #{previous_status} to #{next_status}"
    )
  end

  def received_status_requires_receipt
    return unless status == "received"
    return unless will_save_change_to_status?
    return if purchase_receipts.exists?

    errors.add(
      :status,
      "cannot be marked received without a recorded receipt"
    )
  end
end
