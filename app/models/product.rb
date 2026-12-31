class Product < ApplicationRecord
  belongs_to :business
  belongs_to :category

  has_many :stock_movements, dependent: :restrict_with_error
  has_many :sale_items, dependent: :restrict_with_error
  has_many :order_items, dependent: :restrict_with_error
  has_many :low_stock_alerts, dependent: :restrict_with_error

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  validates :name, presence: true

  validates :sku,
            presence: true,
            uniqueness: { scope: :business_id, case_sensitive: false }

  validates :cost_price,
            numericality: { greater_than_or_equal_to: 0 }

  validates :selling_price,
            numericality: { greater_than_or_equal_to: 0 }

  validates :quantity,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  validates :low_stock_threshold,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  validate :category_belongs_to_business

  def archived?
    archived_at.present?
  end

  def archive!
    update!(archived_at: Time.current)
  end

  def restore!
    update!(archived_at: nil)
  end

  def genuine_stock_activity?
    stock_movements.where.not(movement_type: "opening_stock").exists?
  end

  def can_be_permanently_deleted?
    !genuine_stock_activity? && low_stock_alerts.none?
  end

  private

  def category_belongs_to_business
    return if category.blank? || business.blank?
    return if category.business_id == business_id

    errors.add(:category, "must belong to the selected business")
  end
end