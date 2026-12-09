class BusinessDashboardController < ApplicationController
  before_action :require_login
  before_action :set_business

  def show
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:id])
  end
end