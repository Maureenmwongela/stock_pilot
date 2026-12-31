
module Inventory
  class CheckLowStockAlertsJob < ApplicationJob
    queue_as :default

    def perform
      service = Inventory::CheckLowStockAlerts.new

      unless service.call
        message = "Low-stock alert check completed with errors: #{service.errors.join('; ')}"

        Rails.logger.error(message)

        raise StandardError, message
      end
    end
  end
end
