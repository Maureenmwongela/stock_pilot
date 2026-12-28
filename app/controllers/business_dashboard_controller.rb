class BusinessDashboardController < ApplicationController
  before_action :require_login
  before_action :set_business

  def show
    # Active inventory (archived products are excluded).
    active_products = @business.products.active

    @products_count = active_products.count

    @low_stock_products_count = active_products
      .where("quantity <= low_stock_threshold")
      .count

    # Categories.
    @categories_count = @business.categories.count

    # Sales (cancelled sales are excluded).
    sales = @business.sales.where.not(status: "cancelled")

    @sales_count = sales.count
    @sales_total = sales.sum(:total_amount)

    # Actual payments received.
    @payments_received = SalePayment
      .joins(:sale)
      .where(sales: { business_id: @business.id })
      .where.not(sales: { status: "cancelled" })
      .sum(:amount)

    # Outstanding customer balances.
    @outstanding_balance = [
      @sales_total - @payments_received,
      0
    ].max

    # Orders awaiting fulfilment.
    @active_orders_count = @business.orders
      .where(status: %w[pending confirmed in_progress ready])
      .count

    # Purchases (cancelled purchases are excluded).
    purchases = @business.purchases.where.not(status: "cancelled")

    @purchases_count = purchases.count
    @purchases_total = purchases.sum(:total_amount)

    # Actual payments made to suppliers.
    @supplier_payments_made = SupplierPayment
      .joins(:purchase)
      .where(purchases: { business_id: @business.id })
      .where.not(purchases: { status: "cancelled" })
      .sum(:amount)

    # Outstanding supplier balances.
    @supplier_outstanding_balance = [
      @purchases_total - @supplier_payments_made,
      0
    ].max

    # Purchases with deliveries still outstanding.
    @pending_deliveries_count = purchases
      .where(status: %w[ordered partially_received])
      .count

    # Expenses.
    expenses = @business.expenses

    @expenses_count = expenses.count
    @expenses_total = expenses.sum(:amount)

    @monthly_expenses = expenses
      .where(expense_date: Date.current.beginning_of_month..Date.current.end_of_month)
      .sum(:amount)

    @expense_breakdown = expenses
      .group(:category)
      .sum(:amount)
      .sort_by { |_category, amount| -amount }
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:id])
  end
end
