# Preview all emails at http://localhost:3000/rails/mailers/otp_mailer
class OtpMailerPreview < ActionMailer::Preview

  # Preview this email at http://localhost:3000/rails/mailers/otp_mailer/verification_code
  def verification_code
    OtpMailer.verification_code
  end

end
