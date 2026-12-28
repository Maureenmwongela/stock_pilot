
class SupplierPaymentsController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_purchase

    def create
      service = Purchases::RecordPayment.new(
        purchase: @purchase,
        user: current_user,
        amount: payment_params[:amount],
        payment_method: payment_params[:payment_method],
        paid_at: payment_params[:paid_at].presence || Time.current,
        reference: payment_params[:reference],
        notes: payment_params[:notes]
      )

      if service.call
        redirect_to business_purchase_path(@business, @purchase),
                    notice: "Supplier payment recorded successfully."
      else
        redirect_to business_purchase_path(@business, @purchase),
                    alert: service.errors.to_sentence
      end
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def set_purchase
      @purchase = @business.purchases.find(params[:purchase_id])
    end

    def payment_params
      params.require(:supplier_payment).permit(
        :amount,
        :payment_method,
        :paid_at,
        :reference,
        :notes
      )
    end
  end
