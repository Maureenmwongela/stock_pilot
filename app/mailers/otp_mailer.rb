
class OtpMailer < ApplicationMailer
  def verification_code(user, code, purpose)
    @user = user
    @code = code
    @purpose = purpose.to_s.humanize

    mail(
      to: @user.email,
      subject: "Your StockPilot verification code"
    )
  end
end
