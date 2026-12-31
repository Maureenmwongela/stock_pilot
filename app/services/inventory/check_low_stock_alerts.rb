
module Inventory
  class CheckLowStockAlerts
    attr_reader :errors

    def initialize
      @errors = []
    end

    def call
      check_products
      send_pending_notifications

      errors.empty?
    end

    private

    def check_products
      Product.find_each do |product|
        product.with_lock do
          active_alerts = product.low_stock_alerts.where(
            resolved_at: nil
          )

          if product.archived? ||
             product.quantity > product.low_stock_threshold
            active_alerts.update_all(
              resolved_at: Time.current,
              updated_at: Time.current
            )
          else
            LowStockAlert.create_or_find_by!(
              product_id: product.id,
              resolved_at: nil
            ) do |alert|
              alert.business_id = product.business_id
            end
          end
        end
      end
    end

    def send_pending_notifications
      business_ids = LowStockAlert
        .where(resolved_at: nil, alerted_at: nil)
        .distinct
        .pluck(:business_id)

      business_ids.each do |business_id|
        begin
          business = Business.find(business_id)
          next unless business.low_stock_alerts_enabled?

          alerts = LowStockAlert
            .where(
              business_id: business_id,
              resolved_at: nil,
              alerted_at: nil
            )
            .includes(:product)

          next unless alerts.exists?

          LowStockAlertMailer
            .notification(business, alerts)
            .deliver_now

          alerts.update_all(
            alerted_at: Time.current,
            updated_at: Time.current
          )
        rescue StandardError => e
          errors << "Business #{business_id}: #{e.message}"
        end
      end
    end
  end
end
