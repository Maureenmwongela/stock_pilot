
class OtpChallenge < ApplicationRecord
  belongs_to :user

  PURPOSES = %w[
    password_reset
    login_verification
    email_verification
    phone_verification
  ].freeze

  DELIVERY_METHODS = %w[email sms].freeze

  CODE_LENGTH = 6
  EXPIRY_DURATION = 5.minutes
  MAX_ATTEMPTS = 5

  validates :purpose, inclusion: { in: PURPOSES }
  validates :delivery_method, inclusion: { in: DELIVERY_METHODS }
  validates :code_digest, presence: true
  validates :expires_at, presence: true

  scope :active, -> {
    where(consumed_at: nil).where("expires_at > ?", Time.current)
  }

  def self.issue!(user:, purpose:, delivery_method:, cooldown: nil)
    raise ArgumentError, "Invalid OTP purpose" unless PURPOSES.include?(purpose.to_s)
    raise ArgumentError, "Invalid delivery method" unless DELIVERY_METHODS.include?(delivery_method.to_s)

    user.with_lock do
      if cooldown.present? && where(
        user: user,
        purpose: purpose
      ).where("created_at > ?", cooldown.ago).exists?
      next nil
      end
      where(
        user: user,
        purpose: purpose,
        consumed_at: nil
      ).update_all(
        consumed_at: Time.current,
        updated_at: Time.current
      )

      code = SecureRandom.random_number(10**CODE_LENGTH).to_s.rjust(CODE_LENGTH, "0")

      challenge = create!(
        user: user,
        purpose: purpose,
        delivery_method: delivery_method,
        code_digest: BCrypt::Password.create(code),
        expires_at: EXPIRY_DURATION.from_now,
        attempts: 0
      )

      [challenge, code]
    end
  end

  def verify_code(code)
    with_lock do
      return false if consumed_at.present?
      return false if expires_at <= Time.current
      return false if attempts >= MAX_ATTEMPTS

      increment!(:attempts)

      BCrypt::Password.new(code_digest).is_password?(code.to_s)
    end
  end

  def verify_and_consume!(code)
    with_lock do
      return false if consumed_at.present?
      return false if expires_at <= Time.current
      return false if attempts >= MAX_ATTEMPTS

      increment!(:attempts)

      valid = BCrypt::Password.new(code_digest).is_password?(code.to_s)

      update!(consumed_at: Time.current) if valid

      valid
    end
  end

  def consume!
    with_lock do
      update!(consumed_at: Time.current) if consumed_at.nil?
    end
  end
end
