class ProductsController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_product, only: [:show, :edit, :update, :destroy]

  def index
    @products = @business.products.includes(:category).order(:name)

    @low_stock_products_count = @business.products
      .where("quantity <= low_stock_threshold")
      .count

    if params[:search].present?
      search_term = "%#{ActiveRecord::Base.sanitize_sql_like(params[:search].strip)}%"

      @products = @products.where(
        "products.name ILIKE :term OR products.sku ILIKE :term",
        term: search_term
      )
    end

    if params[:filter] == "low_stock"
      @products = @products.where(
        "products.quantity <= products.low_stock_threshold"
      )
    end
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
      render :new, status: :unprocessable_content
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
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @product.destroy
      redirect_to business_products_path(@business),
                  notice: "Product deleted successfully."
    else
      redirect_to business_products_path(@business),
                  alert: "Unable to delete this product."
    end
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