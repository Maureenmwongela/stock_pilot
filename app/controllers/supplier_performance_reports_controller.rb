
class SupplierPerformanceReportsController < ApplicationController
    before_action :require_login
    before_action :set_business

    COMMITTED_STATUSES = %w[
      ordered
      partially_received
      received
    ].freeze

    def index
      load_supplier_metrics
      load_supplier_performance
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def load_supplier_metrics
      suppliers = @business.suppliers

      @total_suppliers = suppliers.count
      @active_suppliers = suppliers.active.count
      @archived_suppliers = suppliers.archived.count

      committed_purchases = @business.purchases
        .where(status: COMMITTED_STATUSES)

      @committed_purchase_count = committed_purchases.count
      @committed_purchase_value = committed_purchases.sum(:total_amount)

      @total_supplier_payments = SupplierPayment
        .joins(:purchase)
        .where(purchases: {
          business_id: @business.id,
          status: COMMITTED_STATUSES
        })
        .sum(:amount)

      @total_outstanding_balance = committed_purchases.sum do |purchase|
        purchase.balance_due
      end

      @suppliers_with_outstanding_balances = suppliers
        .joins(:purchases)
        .where(purchases: { status: COMMITTED_STATUSES })
        .distinct
        .select do |supplier|
          supplier.purchases
            .where(status: COMMITTED_STATUSES)
            .sum do |purchase|
              purchase.balance_due
            end.positive?
        end
        .count
    end

    def load_supplier_performance
      suppliers = @business.suppliers.includes(
        purchases: [
          :supplier_payments,
          :purchase_items,
          {
            purchase_receipts: :purchase_receipt_items
          }
        ]
      )

      @supplier_performance = suppliers.map do |supplier|
        purchases = supplier.purchases
          .where(status: COMMITTED_STATUSES)

        purchase_count = purchases.count
        purchase_value = purchases.sum(:total_amount)

        ordered_quantity = purchases
          .joins(:purchase_items)
          .sum("purchase_items.quantity")

        received_quantity = PurchaseReceiptItem
          .joins(purchase_receipt: :purchase)
          .joins(:purchase_item)
          .where(purchases: { id: purchases.select(:id) })
          .sum(:quantity_received)

        fulfilment_rate =
          if ordered_quantity.positive?
            (received_quantity.to_f / ordered_quantity * 100).round(2)
          else
            0
          end

        paid_amount = SupplierPayment
          .joins(:purchase)
          .where(purchases: { id: purchases.select(:id) })
          .sum(:amount)

        outstanding_balance = purchases.sum do |purchase|
          purchase.balance_due
        end

        {
          supplier: supplier,
          purchase_count: purchase_count,
          purchase_value: purchase_value,
          ordered_quantity: ordered_quantity,
          received_quantity: received_quantity,
          fulfilment_rate: fulfilment_rate,
          paid_amount: paid_amount,
          outstanding_balance: outstanding_balance
        }
      end

      @supplier_performance = @supplier_performance.sort_by do |performance|
        -performance[:purchase_value]
      end

      @top_suppliers = @supplier_performance.first(5)

      @top_fulfilled_suppliers = @supplier_performance
        .select { |performance| performance[:ordered_quantity].positive? }
        .sort_by { |performance| -performance[:fulfilment_rate] }
        .first(5)
    end
  end
