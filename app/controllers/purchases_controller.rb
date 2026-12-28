
class PurchasesController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_purchase, only: [:show]

    def index
      @status_filter = params[:status].presence || "all"

      purchases_scope = @business.purchases.includes(
        :supplier,
        :purchase_items
      )

      if @status_filter == "all"
        @purchases = purchases_scope.order(created_at: :desc)
      elsif Purchase::DELIVERY_STATUSES.include?(@status_filter)
        @purchases = purchases_scope
          .where(status: @status_filter)
          .order(created_at: :desc)
      else
        @status_filter = "all"
        @purchases = purchases_scope.order(created_at: :desc)
      end

      @purchases_count = @business.purchases.count
      @draft_count = @business.purchases.where(status: "draft").count
      @ordered_count = @business.purchases.where(status: "ordered").count
      @partially_received_count =
        @business.purchases.where(status: "partially_received").count
      @received_count = @business.purchases.where(status: "received").count
    end

    def new
      @purchase = @business.purchases.new
      @suppliers = @business.suppliers.active.order(:name)
      @products = @business.products.active.order(:name)
    end

    def create
      service = Purchases::Create.new(
        business: @business,
        user: current_user,
        supplier_id: purchase_params[:supplier_id],
        items: purchase_params[:items] || [],
        discount_amount: purchase_params[:discount_amount],
        expected_at: purchase_params[:expected_at],
        notes: purchase_params[:notes]
      )

      if service.call
        redirect_to business_purchase_path(@business, service.purchase),
                    notice: "Purchase created successfully."
      else
        @purchase = service.purchase || @business.purchases.new
        @purchase.errors.add(:base, service.errors.join(" "))
        @suppliers = @business.suppliers.active.order(:name)
        @products = @business.products.active.order(:name)
        @submitted_items = purchase_params[:items] || []
        render :new, status: :unprocessable_content
      end
    end

    def show
      @purchase_items = @purchase.purchase_items
        .includes(:product, :purchase_receipt_items)

      @purchase_receipts = @purchase.purchase_receipts
        .order(created_at: :desc)

      @supplier_payments = @purchase.supplier_payments
        .includes(:user)
        .order(paid_at: :desc)

      @remaining_quantities = @purchase_items.each_with_object({}) do |item, remaining|
        received = item.purchase_receipt_items.sum(:quantity_received)
        remaining[item.id] = item.quantity - received
      end
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def set_purchase
      @purchase = @business.purchases.find(params[:id])
    end

    def purchase_params
      params.require(:purchase).permit(
        :supplier_id,
        :discount_amount,
        :expected_at,
        :notes,
        items: [:product_id, :quantity, :unit_cost]
      )
    end
  end
