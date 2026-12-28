class Expense < ApplicationRecord
  CATEGORIES = %w[
    rent
    salaries
    utilities
    transport
    marketing
    maintenance
    supplies
    taxes
    insurance
    other
  ].freeze

  belongs_to :business
  belongs_to :user

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  validates :title, presence: true, length: { maximum: 150 }

  validates :category,
            presence: true,
            inclusion: { in: CATEGORIES }

  validates :amount,
            numericality: { greater_than: 0 }

  validate :amount_must_have_at_most_two_decimal_places

  validates :expense_date, presence: true

  validate :user_belongs_to_business

  def archive!
    update!(archived_at: Time.current)
  end

  def restore!
    update!(archived_at: nil)
  end

  def archived?
    archived_at.present?
  end

  private

  def amount_must_have_at_most_two_decimal_places
    raw_amount = amount_before_type_cast

    return if raw_amount.blank?

    decimal_amount = BigDecimal(raw_amount.to_s)

    return unless decimal_amount.finite?
    return if decimal_amount == decimal_amount.round(2)

    errors.add(:amount, "must have no more than two decimal places")
  rescue ArgumentError
    # The numericality validation handles invalid amount values.
  end

  def user_belongs_to_business
    return if business.nil? || user.nil?
    return if business.user_id == user_id

    errors.add(:user, "must belong to this business")
  end
end