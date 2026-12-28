
class Supplier < ApplicationRecord
  belongs_to :business
  has_many :purchases, dependent: :restrict_with_error
  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  validates :name,
            presence: true,
            uniqueness: { scope: :business_id, case_sensitive: false }

  validate :business_must_exist

  def archived?
    archived_at.present?
  end

  def archive!
    update!(archived_at: Time.current)
  end

  def restore!
    update!(archived_at: nil)
  end

  private

  def business_must_exist
    return if business.blank?
    return if business.persisted?

    errors.add(:business, "must be saved before adding a supplier")
  end
end
