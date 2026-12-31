class LowStockAlertMailerPreview < ActionMailer::Preview
  def notification
    alert = LowStockAlert.includes(:business, :product).first

    return unless alert

    LowStockAlertMailer.notification(
      alert.business,
      LowStockAlert.where(id: alert.id)
    )
  end
end