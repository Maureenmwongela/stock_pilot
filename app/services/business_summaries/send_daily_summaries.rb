
module BusinessSummaries
  class SendDailySummaries
    attr_reader :errors

    def initialize(date: Date.current)
      @date = date
      @errors = []
    end

    def call
      Business.includes(:user).find_each do |business|
        begin
          next unless business.daily_summaries_enabled?

          if business.daily_summary_sent_at &&
             business.daily_summary_sent_at.in_time_zone.to_date == @date
            next
          end

          summary = build_summary(business)

          DailyBusinessSummaryMailer
            .daily_summary(business, summary)
            .deliver_now

          business.update!(daily_summary_sent_at: Time.current)
        rescue StandardError => e
          errors << "Business #{business.id}: #{e.message}"
        end
      end

      errors.empty?
    end

    private

    def build_summary(business)
      sales = business.sales
        .where(sold_at: @date.all_day)
        .where.not(status: "cancelled")

      purchases = business.purchases
        .where(created_at: @date.all_day)
        .where.not(status: "cancelled")

      customer_payments = SalePayment
        .joins(:sale)
        .where(sales: { business_id: business.id })
        .where.not(sales: { status: "cancelled" })
        .where(paid_at: @date.all_day)

      supplier_payments = SupplierPayment
        .joins(:purchase)
        .where(purchases: { business_id: business.id })
        .where.not(purchases: { status: "cancelled" })
        .where(paid_at: @date.all_day)

      all_sales = business.sales.where.not(status: "cancelled")
      all_purchases = business.purchases.where.not(status: "cancelled")

      sales_total = all_sales.sum(:total_amount)

      sales_paid = SalePayment
        .joins(:sale)
        .where(sales: { business_id: business.id })
        .where.not(sales: { status: "cancelled" })
        .sum(:amount)

      purchases_total = all_purchases.sum(:total_amount)

      purchases_paid = SupplierPayment
        .joins(:purchase)
        .where(purchases: { business_id: business.id })
        .where.not(purchases: { status: "cancelled" })
        .sum(:amount)

      expenses = business.expenses.active.where(expense_date: @date)

      low_stock_count = business.products.active
        .where("quantity <= low_stock_threshold")
        .count

      awaiting_orders_count = business.orders
        .where(status: %w[pending confirmed in_progress ready])
        .count

      {
        "Sales today" => money(business, sales.sum(:total_amount)),
        "Number of sales today" => sales.count,
        "Customer payments received today" => money(business, customer_payments.sum(:amount)),
        "Purchases today" => money(business, purchases.sum(:total_amount)),
        "Number of purchases today" => purchases.count,
        "Supplier payments made today" => money(business, supplier_payments.sum(:amount)),
        "Expenses today" => money(business, expenses.sum(:amount)),
        "Low-stock products" => low_stock_count,
        "Orders awaiting fulfilment" => awaiting_orders_count,
        "Outstanding customer balances" => money(business, [sales_total - sales_paid, 0].max),
        "Outstanding supplier balances" => money(business, [purchases_total - purchases_paid, 0].max)
      }
    end

    def money(business, amount)
      "#{business.currency} #{format('%.2f', amount)}"
    end
  end
end
