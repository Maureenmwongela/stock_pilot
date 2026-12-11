
class SalePaymentsController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_sale

    def create
      payment_recorded = false

      @sale.with_lock do
        @payment = @sale.sale_payments.new(payment_params)
        @payment.user = current_user
        @payment.paid_at = Time.current

        if @payment.save
          @sale.refresh_payment_status!
          payment_recorded = true
        end
      end

      unless payment_recorded
        redirect_to business_sale_path(@business, @sale),
                    alert: @payment.errors.full_messages.to_sentence
        return
      end

      notice = "Payment recorded successfully."

      begin
        Receipts::Generate.new(@sale.reload).call
        notice = "Payment recorded and PDF receipt updated successfully."
      rescue StandardError => e
        Rails.logger.error(
          "Receipt PDF update failed for sale #{@sale.id}: #{e.message}"
        )
        notice = "Payment recorded, but the PDF receipt could not be updated."
      end

      redirect_to business_sale_path(@business, @sale),
                  notice: notice

    rescue ActiveRecord::RecordInvalid => e
      redirect_to business_sale_path(@business, @sale),
                  alert: e.record.errors.full_messages.to_sentence
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def set_sale
      @sale = @business.sales.find(params[:sale_id])
    end

    def payment_params
      params.require(:sale_payment).permit(
        :amount,
        :payment_method,
        :reference
      )
    end
  end
