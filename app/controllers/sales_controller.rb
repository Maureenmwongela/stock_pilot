
class SalesController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_sale, only: [:show]

  def index
    @date_filter = params[:period].presence || "all"

    sales_scope = @business.sales
      .includes(:user, :sale_items, :sale_payments)

    case @date_filter
    when "today"
      sales_scope = sales_scope.where(sold_at: Time.zone.today.all_day)
    when "week"
      sales_scope = sales_scope.where(sold_at: Time.zone.today.all_week)
    when "month"
      sales_scope = sales_scope.where(sold_at: Time.zone.today.all_month)
    when "year"
      sales_scope = sales_scope.where(sold_at: Time.zone.today.all_year)
    when "custom"
      if params[:start_date].present? && params[:end_date].present?
        begin
          start_date = Date.iso8601(params[:start_date])
          end_date = Date.iso8601(params[:end_date])

          if start_date <= end_date
            sales_scope = sales_scope.where(
              sold_at: start_date.beginning_of_day..end_date.end_of_day
            )
          else
            flash.now[:alert] = "Start date cannot be after end date."
          end
        rescue Date::Error
          flash.now[:alert] = "Please enter valid dates."
        end
      end
    end

    @sales = sales_scope.order(sold_at: :desc)

    revenue_sales = @sales.reject { |sale| sale.status == "cancelled" }

    @total_sales_value = revenue_sales.sum { |sale| sale.total_amount.to_d }
    @total_collected = revenue_sales.sum do |sale|
      sale.sale_payments.sum { |payment| payment.amount.to_d }
    end

    @total_outstanding = revenue_sales.sum do |sale|
      [
        sale.total_amount.to_d -
          sale.sale_payments.sum { |payment| payment.amount.to_d },
        0
      ].max
    end

    @transaction_count = @sales.count

    dates = (6.days.ago.to_date..Date.current).to_a

    sales_by_day = @business.sales
      .where(sold_at: dates.first.beginning_of_day..Time.current)
      .where.not(status: "cancelled")
      .group("DATE(sold_at)")
      .sum(:total_amount)

    @sales_chart_data = dates.map do |date|
      {
        date: date,
        total: sales_by_day[date] || sales_by_day[date.to_s] || 0
      }
    end

    revenue_scope = @business.sales.where.not(status: "cancelled")

    today = Date.current
    yesterday = today.yesterday

    @today_revenue = revenue_scope
      .where(sold_at: today.all_day)
      .sum(:total_amount)

    @yesterday_revenue = revenue_scope
      .where(sold_at: yesterday.all_day)
      .sum(:total_amount)

    current_month = today.beginning_of_month..today.end_of_month
    last_month_date = today.prev_month
    previous_month = last_month_date.beginning_of_month..last_month_date.end_of_month

    @this_month_revenue = revenue_scope
      .where(sold_at: current_month)
      .sum(:total_amount)

    @last_month_revenue = revenue_scope
      .where(sold_at: previous_month)
      .sum(:total_amount)

    @daily_growth = revenue_growth(@today_revenue, @yesterday_revenue)
    @monthly_growth = revenue_growth(@this_month_revenue, @last_month_revenue)

    @best_sales_day = @sales_chart_data.max_by do |item|
      item[:total].to_d
    end
  end

  def new
    @sale = @business.sales.new
    load_products
  end

  def create
    service = Sales::Create.new(
      business: @business,
      user: current_user,
      items: sale_params[:items] || [],
      discount_amount: sale_params[:discount_amount],
      payment_amount: sale_params[:payment_amount],
      payment_method: sale_params[:payment_method],
      payment_reference: sale_params[:payment_reference],
      due_date: sale_params[:due_date],
      customer_name: sale_params[:customer_name],
      customer_email: sale_params[:customer_email],
      customer_phone: sale_params[:customer_phone]
    )

    if service.call
      receipt_message = "Sale recorded successfully."

      begin
        Receipts::Generate.new(service.sale).call
        receipt_message = "Sale recorded and receipt PDF saved successfully."
      rescue StandardError => e
        Rails.logger.error(
          "Receipt PDF generation failed for sale #{service.sale.id}: #{e.message}"
        )
        receipt_message = "Sale recorded, but the PDF receipt could not be saved."
      end

      redirect_to business_sale_path(@business, service.sale),
                  notice: receipt_message
    else
      @sale = service.sale
      @sale.errors.add(:base, service.errors.join(" "))
      load_products
      render :new, status: :unprocessable_content
    end
  end

  def show
    @sale_items = @sale.sale_items.includes(:product)
    @payments = @sale.sale_payments.includes(:user).order(paid_at: :desc)
  end

  private

  def revenue_growth(current, previous)
    return 0.0 if previous.to_d.zero?

    ((current.to_d - previous.to_d) / previous.to_d * 100).round(1)
  end

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_sale
    @sale = @business.sales.find(params[:id])
  end

  def load_products
    @products = @business.products.active.order(:name)
  end

  def sale_params
    params.require(:sale).permit(
      :discount_amount,
      :payment_amount,
      :payment_method,
      :payment_reference,
      :due_date,
      :customer_name,
      :customer_email,
      :customer_phone,
      items: [:product_id, :quantity]
    )
  end
end
