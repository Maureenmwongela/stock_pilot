
class User < ApplicationRecord
  has_many :businesses, dependent: :restrict_with_error
  has_many :sales, dependent: :restrict_with_error
  has_many :orders, dependent: :restrict_with_error
  has_many :expenses, dependent: :restrict_with_error
  has_many :trusted_devices, dependent: :delete_all
  has_secure_password

  generates_token_for :password_reset, expires_in: 15.minutes do
    password_digest
  end

  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :name, presence: true

  validates :email,
            presence: true,
            uniqueness: { case_sensitive: false },
            format: { with: URI::MailTo::EMAIL_REGEXP }

  validates :phone_number,
            format: { with: /\A\+[1-9]\d{7,14}\z/ },
            uniqueness: true,
            allow_blank: true

  before_validation :normalize_email
  before_validation :normalize_phone_number

  def email_verified?
    email_verified_at.present?
  end

  def phone_verified?
    phone_verified_at.present?
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def normalize_phone_number
    self.phone_number = phone_number.to_s.strip.presence
  end
end
