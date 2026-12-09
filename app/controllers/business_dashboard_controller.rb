
class BusinessDashboardController < ApplicationController
  before_action :require_login
  before_action :set_business

  def show
    @products_count = @business.products.count

    @low_stock_products_count = @business.products
      .where("quantity <= low_stock_threshold")
      .count
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:id])
  end
end
