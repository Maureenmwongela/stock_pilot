class BusinessesController < ApplicationController
  before_action :require_login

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

  private

  def business_params
    params.require(:business).permit(
      :name,
      :business_type,
      :phone,
      :email,
      :address,
      :logo
    )
  end
end