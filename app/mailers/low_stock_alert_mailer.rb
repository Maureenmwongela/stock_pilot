
class LowStockAlertMailer < ApplicationMailer
  def notification(business, alerts)
    @business = business
    @alerts = alerts.includes(:product)

    mail(
      to: @business.user.email,
      subject: "Low stock alert - #{@business.name}"
    )
  end
end
