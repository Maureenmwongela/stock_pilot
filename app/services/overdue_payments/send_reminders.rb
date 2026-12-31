
module OverduePayments
  class SendReminders
    attr_reader :errors

    def initialize
      @errors = []
    end

    def call
      send_customer_reminders
      send_supplier_reminders
      send_daily_summaries

      errors.empty?
    end

    private

    def send_customer_reminders
      Sale.overdue.find_each do |sale|
        next if sale.customer_email.blank?
        next unless sale.business.customer_payment_reminders_enabled?
        next unless reminder_due?(sale.customer_reminded_at)

        begin
          OverduePaymentMailer
            .customer_reminder(sale)
            .deliver_now

          sale.update!(customer_reminded_at: Time.current)
        rescue StandardError => e
          errors << "Sale #{sale.id}: #{e.message}"
        end
      end
    end

    def send_supplier_reminders
      purchases = Purchase.overdue
        .joins(:supplier)
        .merge(Supplier.active)
        .includes(:supplier)

      purchases.find_each do |purchase|
        next unless purchase.business.supplier_payment_reminders_enabled?
        next if purchase.supplier.email.blank?
        next unless reminder_due?(purchase.supplier_reminded_at)

        begin
          OverduePaymentMailer
            .supplier_reminder(purchase)
            .deliver_now

          purchase.update!(supplier_reminded_at: Time.current)
        rescue StandardError => e
          errors << "Purchase #{purchase.id}: #{e.message}"
        end
      end
    end

    def send_daily_summaries
      business_ids = Sale.overdue.distinct.pluck(:business_id) +
                     Purchase.overdue.distinct.pluck(:business_id)

      business_ids.uniq.each do |business_id|
        begin
          business = Business.includes(:user).find(business_id)
          next unless business.overdue_summaries_enabled?
          next unless reminder_due?(business.overdue_summary_sent_at)

          sales = Sale.overdue.where(business_id: business_id)
          purchases = Purchase.overdue.where(business_id: business_id)

          next unless sales.exists? || purchases.exists?

          OverduePaymentMailer
            .daily_summary(business, sales, purchases)
            .deliver_now

          business.update!(
            overdue_summary_sent_at: Time.current
          )
        rescue StandardError => e
          errors << "Business #{business_id}: #{e.message}"
        end
      end
    end

    def reminder_due?(timestamp)
      timestamp.nil? || timestamp < Time.current.beginning_of_day
    end
  end
end
