class ProductsController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_product, only: [
    :show, :edit, :update, :destroy, :archive, :restore
  ]
  before_action :prevent_archived_product_changes, only: [:edit, :update]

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

    opening_quantity = @product.quantity
    @product.quantity = 0

    creation_succeeded = false

    Product.transaction do
      if @product.save
        service = Inventory::RecordMovement.new(
          product: @product,
          user: current_user,
          movement_type: "opening_stock",
          quantity_change: opening_quantity,
          notes: "Opening stock recorded when product was created."
        )

        if service.call
          creation_succeeded = true
        else
          service.errors.each do |message|
            @product.errors.add(:base, message)
          end

          raise ActiveRecord::Rollback
        end
      else
        raise ActiveRecord::Rollback
      end
    end

    if creation_succeeded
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
              alert: "This product has stock activity or alert history and cannot be deleted. Archive it instead."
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

  def prevent_archived_product_changes
    return unless @product.archived?

    redirect_to archived_business_products_path(@business),
                alert: "Archived products cannot be edited. Restore the product first."
  end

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
