
class ProductsController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_product, only: [
    :show, :edit, :update, :destroy, :archive, :restore
  ]

  def index
    @products = @business.products.active
      .includes(:category)
      .order(:name)

    @low_stock_products_count = @business.products.active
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

  def archived
    @products = @business.products.archived
      .includes(:category)
      .order(:name)
  end

  def new
    @product = @business.products.new
    @categories = @business.categories.order(:name)
  end

  def create
    @product = @business.products.new(create_product_params)
    @categories = @business.categories.order(:name)

    begin
      Product.transaction do
        if @product.save
          StockMovement.create!(
            product: @product,
            user: current_user,
            movement_type: "opening_stock",
            quantity_change: @product.quantity,
            quantity_before: 0,
            quantity_after: @product.quantity,
            notes: "Opening stock recorded when product was created."
          )
        else
          raise ActiveRecord::Rollback
        end
      end

      if @product.persisted?
        redirect_to business_products_path(@business),
                    notice: "Product created successfully."
      else
        render :new, status: :unprocessable_content
      end
    rescue ActiveRecord::RecordInvalid => e
      @product.errors.add(:base, e.message) if @product.errors.empty?
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @categories = @business.categories.order(:name)
  end

  def update
    @categories = @business.categories.order(:name)

    if @product.update(update_product_params)
      redirect_to business_product_path(@business, @product),
                  notice: "Product updated successfully."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def archive
    @product.archive!

    redirect_to business_products_path(@business),
                notice: "Product archived successfully."
  end

  def restore
    @product.restore!

    redirect_to archived_business_products_path(@business),
                notice: "Product restored successfully."
  end

  def destroy
    unless @product.can_be_permanently_deleted?
      redirect_to business_product_path(@business, @product),
                  alert: "This product has stock activity and cannot be deleted. Archive it instead."
      return
    end

    Product.transaction do
      @product.stock_movements
        .where(movement_type: "opening_stock")
        .destroy_all

      @product.destroy!
    end

    redirect_to business_products_path(@business),
                notice: "Product deleted successfully."
  rescue ActiveRecord::RecordNotDestroyed, ActiveRecord::InvalidForeignKey
    redirect_to business_products_path(@business),
                alert: "Unable to delete this product because it has stock records."
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_product
    @product = @business.products.find(params[:id])
  end

  def create_product_params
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

  def update_product_params
    params.require(:product).permit(
      :name,
      :sku,
      :description,
      :cost_price,
      :selling_price,
      :low_stock_threshold,
      :category_id
    )
  end
end
