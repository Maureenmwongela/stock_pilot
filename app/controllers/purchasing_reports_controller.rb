class PurchasingReportsController < ApplicationController
    before_action :require_login
    before_action :set_business

    COMMITTED_STATUSES = %w[
      ordered
      partially_received
      received
    ].freeze

    def index
      set_date_range
      load_purchase_metrics
      load_payment_metrics
      load_receipt_metrics
      load_supplier_balances
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def set_date_range
      @start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
      @end_date = parse_date(params[:end_date]) || Date.current

      if @start_date > @end_date
        @date_error = "The start date cannot be after the end date."
        @start_date = Date.current.beginning_of_month
        @end_date = Date.current
      end

      @date_range = @start_date.beginning_of_day..@end_date.end_of_day
    end

    def parse_date(value)
      return if value.blank?

      Date.iso8601(value)
    rescue ArgumentError, TypeError
      nil
    end

    def load_purchase_metrics
      purchases = @business.purchases.where(created_at: @date_range)

      @draft_purchases_count = purchases.where(status: "draft").count
      @cancelled_purchases_count = purchases.where(status: "cancelled").count

      committed_purchases = purchases.where(status: COMMITTED_STATUSES)

      @purchases_count = committed_purchases.count
      @purchases_total = committed_purchases.sum(:total_amount)

      @purchase_status_breakdown = purchases
        .group(:status)
        .count

      @supplier_purchase_breakdown = committed_purchases
        .joins(:supplier)
        .group("suppliers.name")
        .sum(:total_amount)
        .sort_by { |_supplier, amount| -amount }
    end

    def load_payment_metrics
      payments = SupplierPayment
        .joins(:purchase)
        .where(purchases: { business_id: @business.id })
        .where.not(purchases: { status: "cancelled" })
        .where(paid_at: @date_range)

      @supplier_payments_total = payments.sum(:amount)
      @supplier_payments_count = payments.count

      @payment_method_breakdown = payments
        .group(:payment_method)
        .sum(:amount)
        .sort_by { |_method, amount| -amount }
    end

    def load_receipt_metrics
      receipts = PurchaseReceipt
        .joins(:purchase)
        .where(purchases: { business_id: @business.id })
        .where(received_at: @date_range)

      @receipts_count = receipts.count

      receipt_items = PurchaseReceiptItem
        .joins(:purchase_receipt, :purchase_item)
        .joins(purchase_receipt: :purchase)
        .where(purchases: { business_id: @business.id })
        .where(purchase_receipts: { received_at: @date_range })

      @quantity_received = receipt_items.sum(:quantity_received)

      @received_goods_value = receipt_items.sum(
        "purchase_receipt_items.quantity_received * purchase_items.unit_cost"
      )
    end

    def load_supplier_balances
      committed_purchases = @business.purchases
        .where(status: COMMITTED_STATUSES)
        .includes(:supplier)

      payments_by_purchase = SupplierPayment
        .joins(:purchase)
        .where(purchases: {
          business_id: @business.id,
          status: COMMITTED_STATUSES
        })
        .group(:purchase_id)
        .sum(:amount)

      balances = Hash.new(0)

      committed_purchases.each do |purchase|
        paid = payments_by_purchase.fetch(purchase.id, 0)
        balance = [purchase.total_amount - paid, 0].max

        balances[purchase.supplier.name] += balance if balance.positive?
      end

      @supplier_outstanding_balances = balances
        .sort_by { |_supplier, balance| -balance }
    end
  end
