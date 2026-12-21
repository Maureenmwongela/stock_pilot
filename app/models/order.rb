
class Order < ApplicationRecord
  STATUSES = %w[
    pending
    confirmed
    in_progress
    ready
    completed
    cancelled
  ].freeze

  ALLOWED_TRANSITIONS = {
    "pending" => %w[confirmed cancelled],
    "confirmed" => %w[in_progress cancelled],
    "in_progress" => %w[ready cancelled],
    "ready" => %w[cancelled],
    "completed" => [],
    "cancelled" => []
  }.freeze

  belongs_to :business
  belongs_to :user
  belongs_to :sale, optional: true

  has_many :order_items, dependent: :restrict_with_error

  validates :order_number, presence: true, uniqueness: true
  validates :customer_name, presence: true

  validates :status,
            presence: true,
            inclusion: { in: STATUSES }

  validates :subtotal,
            :discount_amount,
            :total_amount,
            numericality: { greater_than_or_equal_to: 0 }

  validate :discount_does_not_exceed_subtotal
  validate :total_matches_amounts
  validate :sale_only_for_completed_order
  validate :completed_order_must_have_sale
  validate :user_belongs_to_business
  validate :status_transition_is_allowed, on: :update

  def pending?
    status == "pending"
  end

  def completed?
    status == "completed"
  end

  def cancelled?
    status == "cancelled"
  end

  def fulfilment_allowed?
    ready? && sale_id.nil?
  end

  def ready?
    status == "ready"
  end

  private

  def discount_does_not_exceed_subtotal
    return if discount_amount.nil? || subtotal.nil?
    return unless discount_amount > subtotal

    errors.add(:discount_amount, "cannot exceed the subtotal")
  end

  def total_matches_amounts
    return if subtotal.nil? || discount_amount.nil? || total_amount.nil?

    expected_total = subtotal - discount_amount

    return if total_amount == expected_total

    errors.add(:total_amount, "must equal subtotal minus discount")
  end

  def sale_only_for_completed_order
    return if sale.nil? || completed?

    errors.add(:sale, "can only be attached to a completed order")
  end

  def completed_order_must_have_sale
    return unless completed?
    return if sale.present?

    errors.add(:sale, "must be present for a completed order")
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

    if previous_status == "ready" &&
       next_status == "completed" &&
       sale.present? &&
       will_save_change_to_sale_id?
      return
    end

    return if ALLOWED_TRANSITIONS.fetch(previous_status, []).include?(next_status)

    errors.add(
      :status,
      "cannot change from #{previous_status} to #{next_status}"
    )
  end
end
