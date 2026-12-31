class OrdersController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_order, only: [:show, :update, :fulfil]

  def index
    @status_filter = params[:status].presence || "all"

    orders_scope = @business.orders.includes(:order_items)

    if @status_filter == "all"
      @orders = orders_scope.order(created_at: :desc)
    elsif Order::STATUSES.include?(@status_filter)
      @orders = orders_scope
        .where(status: @status_filter)
        .order(created_at: :desc)
    else
      @status_filter = "all"
      @orders = orders_scope.order(created_at: :desc)
    end

    @orders_count = @business.orders.count
    @pending_count = @business.orders.where(status: "pending").count
    @active_count = @business.orders.where(
      status: %w[confirmed in_progress ready]
    ).count
    @completed_count = @business.orders.where(status: "completed").count
  end

  def new
    @order = @business.orders.new
    @products = @business.products.active.order(:name)
  end

  def create
    service = Orders::Create.new(
      business: @business,
      user: current_user,
      customer_name: order_params[:customer_name],
      customer_phone: order_params[:customer_phone],
      customer_email: order_params[:customer_email],
      items: order_params[:items] || [],
      discount_amount: order_params[:discount_amount],
      expected_at: order_params[:expected_at],
      due_date: order_params[:due_date],
      notes: order_params[:notes]
    )

    if service.call
      redirect_to business_order_path(@business, service.order),
                  notice: "Order created successfully."
    else
      @order = service.order
      @order.errors.add(:base, service.errors.join(" "))
      @products = @business.products.active.order(:name)

      render :new, status: :unprocessable_content
    end
  end

  def show
    @order_items = @order.order_items.includes(:product)
  end

  def fulfil
    service = Orders::Fulfil.new(
      order: @order,
      user: current_user
    )

    if service.call
      begin
        Receipts::Generate.new(service.sale).call
      rescue StandardError => e
        Rails.logger.error(
          "Receipt generation failed for sale #{service.sale.id}: #{e.message}"
        )
      end

      redirect_to business_order_path(@business, @order),
                  notice: "Order fulfilled successfully. Stock has been deducted and a sale created."
    else
      redirect_to business_order_path(@business, @order),
                  alert: service.errors.to_sentence
    end
  end

  def update
    new_status = order_params[:status]

    unless Order::STATUSES.include?(new_status)
      redirect_to business_order_path(@business, @order),
                  alert: "Invalid order status."
      return
    end

    if @order.sale_id.present?
      redirect_to business_order_path(@business, @order),
                  alert: "A fulfilled order cannot change status."
      return
    end

    if @order.update(status: new_status)
      redirect_to business_order_path(@business, @order),
                  notice: "Order status updated successfully."
    else
      redirect_to business_order_path(@business, @order),
                  alert: @order.errors.full_messages.to_sentence
    end
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_order
    @order = @business.orders.find(params[:id])
  end

  def order_params
    params.require(:order).permit(
      :customer_name,
      :customer_phone,
      :customer_email,
      :discount_amount,
      :expected_at,
      :due_date,
      :notes,
      :status,
      items: [:product_id, :quantity]
    )
  end
end
