class User < ApplicationRecord
  has_many :businesses, dependent: :restrict_with_error
    has_secure_password
    validates :password, length: { minimum: 8 }, allow_nil: true

    before_validation :normalize_email

    validates :name, presence: true

    validates :email,
              presence: true,
              uniqueness: { case_sensitive: false },
              format: { with: URI::MailTo::EMAIL_REGEXP }

    private

    def normalize_email
      self.email = email.to_s.strip.downcase
    end
  end