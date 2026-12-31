
class SupplierPerformanceReportsController < ApplicationController
  before_action :require_login
  before_action :set_business

  COMMITTED_STATUSES = %w[
    ordered
    partially_received
    received
  ].freeze

  def index
    load_committed_purchase_aggregates
    load_supplier_metrics
    load_supplier_performance
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def load_committed_purchase_aggregates
    committed_purchases = @business.purchases
      .where(status: COMMITTED_STATUSES)

    @committed_purchase_count = committed_purchases.count
    @committed_purchase_value = committed_purchases.sum(:total_amount)

    @payments_by_purchase = SupplierPayment
      .joins(:purchase)
      .where(purchases: {
        business_id: @business.id,
        status: COMMITTED_STATUSES
      })
      .group(:purchase_id)
      .sum(:amount)

    @payments_by_supplier = SupplierPayment
      .joins(:purchase)
      .where(purchases: {
        business_id: @business.id,
        status: COMMITTED_STATUSES
      })
      .group("purchases.supplier_id")
      .sum(:amount)

    @outstanding_by_supplier = Hash.new(0)

    committed_purchases
      .pluck(:id, :supplier_id, :total_amount)
      .each do |purchase_id, supplier_id, total_amount|
        paid = @payments_by_purchase.fetch(purchase_id, 0)
        balance = [total_amount - paid, 0].max

        @outstanding_by_supplier[supplier_id] += balance
      end
  end

  def load_supplier_metrics
    suppliers = @business.suppliers

    @total_suppliers = suppliers.count
    @active_suppliers = suppliers.active.count
    @archived_suppliers = suppliers.archived.count

    @total_supplier_payments = @payments_by_supplier.values.sum
    @total_outstanding_balance = @outstanding_by_supplier.values.sum

    @suppliers_with_outstanding_balances =
      @outstanding_by_supplier.count do |_supplier_id, balance|
        balance.positive?
      end
  end

  def load_supplier_performance
    suppliers = @business.suppliers.to_a

    committed_purchases = @business.purchases
      .where(status: COMMITTED_STATUSES)

    purchase_counts = committed_purchases
      .group(:supplier_id)
      .count

    purchase_values = committed_purchases
      .group(:supplier_id)
      .sum(:total_amount)

    ordered_quantities = PurchaseItem
      .joins(:purchase)
      .where(purchases: {
        business_id: @business.id,
        status: COMMITTED_STATUSES
      })
      .group("purchases.supplier_id")
      .sum(:quantity)

    received_quantities = PurchaseReceiptItem
      .joins(purchase_receipt: :purchase)
      .where(purchases: {
        business_id: @business.id,
        status: COMMITTED_STATUSES
      })
      .group("purchases.supplier_id")
      .sum(:quantity_received)

    delivery_metrics = Hash.new do |hash, supplier_id|
      hash[supplier_id] = {
        on_time_deliveries: 0,
        late_deliveries: 0,
        pending_deliveries: 0
      }
    end

    committed_purchases
      .pluck(:supplier_id, :status, :expected_at, :received_at)
      .each do |supplier_id, status, expected_at, received_at|
        next unless expected_at.present?

        metrics = delivery_metrics[supplier_id]

        if status == "received" && received_at.present?
          if received_at <= expected_at
            metrics[:on_time_deliveries] += 1
          else
            metrics[:late_deliveries] += 1
          end
        elsif %w[ordered partially_received].include?(status)
          metrics[:pending_deliveries] += 1
        end
      end

    @supplier_performance = suppliers.map do |supplier|
      supplier_id = supplier.id

      purchase_count = purchase_counts.fetch(supplier_id, 0)
      purchase_value = purchase_values.fetch(supplier_id, 0)
      ordered_quantity = ordered_quantities.fetch(supplier_id, 0)
      received_quantity = received_quantities.fetch(supplier_id, 0)

      fulfilment_rate =
        if ordered_quantity.positive?
          (received_quantity.to_f / ordered_quantity * 100).round(2)
        else
          0
        end

      metrics = delivery_metrics[supplier_id]

      completed_deliveries =
        metrics[:on_time_deliveries] + metrics[:late_deliveries]

      on_time_rate =
        if completed_deliveries.positive?
          (metrics[:on_time_deliveries].to_f / completed_deliveries * 100).round(2)
        else
          0
        end

      {
        supplier: supplier,
        purchase_count: purchase_count,
        purchase_value: purchase_value,
        ordered_quantity: ordered_quantity,
        received_quantity: received_quantity,
        fulfilment_rate: fulfilment_rate,
        on_time_deliveries: metrics[:on_time_deliveries],
        late_deliveries: metrics[:late_deliveries],
        pending_deliveries: metrics[:pending_deliveries],
        on_time_rate: on_time_rate,
        paid_amount: @payments_by_supplier.fetch(supplier_id, 0),
        outstanding_balance: @outstanding_by_supplier.fetch(supplier_id, 0)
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
