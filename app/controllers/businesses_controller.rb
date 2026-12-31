
class BusinessesController < ApplicationController
  before_action :require_login
  before_action :set_business, only: [:edit, :update]

  def index
    @businesses = current_user.businesses.order(created_at: :desc)
  end

  def new
    @business = current_user.businesses.new
  end

  def create
    @business = current_user.businesses.new(business_params)

    if @business.save
      redirect_to root_path, notice: "Your business has been registered successfully."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @business.update(business_params)
      redirect_to business_dashboard_path(@business),
                  notice: "Business details updated successfully."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:id])
  end

  def business_params
    params.require(:business).permit(
      :name,
      :business_type,
      :currency,
      :phone,
      :email,
      :address,
      :logo,
      :low_stock_alerts_enabled,
      :customer_payment_reminders_enabled,
      :supplier_payment_reminders_enabled,
      :overdue_summaries_enabled,
      :daily_summaries_enabled
    )
  end
end
