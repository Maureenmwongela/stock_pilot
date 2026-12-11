
class SalesController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_sale, only: [:show]

    def index
      @sales = @business.sales
        .includes(:user, :sale_items, :sale_payments)
        .order(sold_at: :desc)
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
        payment_reference: sale_params[:payment_reference]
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
        items: [:product_id, :quantity]
      )
    end
  end
