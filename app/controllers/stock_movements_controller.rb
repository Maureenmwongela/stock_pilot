
class StockMovementsController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_product

    def index
      @stock_movements = @product.stock_movements
        .includes(:user)
        .order(created_at: :desc)
    end

    def new
      @stock_movement = @product.stock_movements.new
    end
def create
  @stock_movement = @product.stock_movements.new
  @stock_movement.user = current_user

  if @product.archived?
    redirect_to business_product_path(@business, @product),
                alert: "Archived products cannot receive stock movements."
    return
  end

  movement_type = params.dig(:stock_movement, :movement_type).to_s
  amount = params.dig(:stock_movement, :amount).to_s
  notes = stock_movement_params[:notes]

  unless %w[received sold damaged adjustment].include?(movement_type)
    @stock_movement.errors.add(:movement_type, "is invalid")
    render :new, status: :unprocessable_content
    return
  end

  unless amount.match?(/\A-?\d+\z/)
    @stock_movement.errors.add(:base, "Enter a valid whole-number quantity.")
    render :new, status: :unprocessable_content
    return
  end

  amount = amount.to_i

  if amount.zero?
    @stock_movement.errors.add(:base, "Quantity must not be zero.")
    render :new, status: :unprocessable_content
    return
  end

  quantity_change =
    case movement_type
    when "received"
      amount.abs
    when "sold", "damaged"
      -amount.abs
    when "adjustment"
      amount
    end

  service = Inventory::RecordMovement.new(
    product: @product,
    user: current_user,
    movement_type: movement_type,
    quantity_change: quantity_change,
    notes: notes
  )

  if service.call
    redirect_to business_product_stock_movements_path(@business, @product),
                notice: "Stock movement recorded successfully."
  else
    service.errors.each do |message|
      @stock_movement.errors.add(:base, message)
    end

    render :new, status: :unprocessable_content
  end
end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end
    def stock_movement_params
      params.require(:stock_movement).permit(:notes)
    end
    def set_product
      @product = @business.products.find(params[:product_id])
    end
  end
