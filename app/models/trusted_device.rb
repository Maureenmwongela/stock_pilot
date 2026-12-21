class TrustedDevice < ApplicationRecord
  belongs_to :user

  TOKEN_LENGTH = 32
  TRUST_DURATION = 30.days

  validates :token_digest, presence: true,
                           uniqueness: true,
                           format: { with: /\A[0-9a-f]{64}\z/ }

  validates :name, presence: true
  validates :expires_at, presence: true

  scope :active, -> {
    where(revoked_at: nil).where("expires_at > ?", Time.current)
  }

  def self.generate_token
    SecureRandom.hex(TOKEN_LENGTH)
  end

  def self.digest_token(token)
    Digest::SHA256.hexdigest(token.to_s)
  end

  def self.find_active_for(user:, token:)
    return nil if token.blank?

    active.find_by(
      user: user,
      token_digest: digest_token(token)
    )
  end

  def self.trust!(user:, token:, name:)
    raise ArgumentError, "Token cannot be blank" if token.blank?

    create!(
      user: user,
      token_digest: digest_token(token),
      name: name.to_s.truncate(100),
      last_used_at: Time.current,
      expires_at: TRUST_DURATION.from_now
    )
  end

  def trusted?
    revoked_at.nil? && expires_at > Time.current
  end

  def touch_usage!
    update!(last_used_at: Time.current)
  end

  def revoke!
    update!(revoked_at: Time.current) if revoked_at.nil?
  end
end