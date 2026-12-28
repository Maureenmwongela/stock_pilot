
class PurchaseReceiptsController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_purchase

  def create
    service = Purchases::Receive.new(
      purchase: @purchase,
      user: current_user,
      items: Array(receipt_params[:items])
        .map(&:to_h)
        .reject { |item| item["quantity_received"].blank? },
      delivery_reference: receipt_params[:delivery_reference],
      notes: receipt_params[:notes],
      received_at: receipt_params[:received_at].presence || Time.current
    )

    if service.call
      redirect_to business_purchase_path(@business, @purchase),
                  notice: "Purchase delivery recorded successfully."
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

  def receipt_params
    params.require(:purchase_receipt).permit(
      :delivery_reference,
      :notes,
      :received_at,
      items: [:purchase_item_id, :quantity_received]
    )
  end
end
