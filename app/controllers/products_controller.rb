class ProductsController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_product, only: [:show, :edit, :update, :destroy]

  def index
    @products = @business.products.includes(:category).order(:name)
  end

  def show
  end

  def new
    @product = @business.products.new
    @categories = @business.categories.order(:name)
  end

  def create
    @product = @business.products.new(product_params)
    @categories = @business.categories.order(:name)

    if @product.save
      redirect_to business_products_path(@business),
                  notice: "Product created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @categories = @business.categories.order(:name)
  end

  def update
    @categories = @business.categories.order(:name)

    if @product.update(product_params)
      redirect_to business_product_path(@business, @product),
                  notice: "Product updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @product.destroy
    redirect_to business_products_path(@business),
                notice: "Product deleted successfully."
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_product
    @product = @business.products.find(params[:id])
  end

  def product_params
    params.require(:product).permit(
      :name,
      :sku,
      :description,
      :cost_price,
      :selling_price,
      :quantity,
      :low_stock_threshold,
      :category_id
    )
  end
end