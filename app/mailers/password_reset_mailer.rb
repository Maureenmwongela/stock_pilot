class PasswordResetMailer < ApplicationMailer
    def reset_email(user, token)
      @user = user
      @token = token

      mail(
        to: @user.email,
        subject: "Reset your StockPilot password"
      )
    end
  end