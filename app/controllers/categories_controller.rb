
class CategoriesController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_category, only: [:edit, :update, :destroy]

  def index
    @categories = @business.categories.order(:name)
  end

  def new
    @category = @business.categories.new
  end

  def create
    @category = @business.categories.new(category_params)

    if @category.save
      redirect_to business_categories_path(@business),
                  notice: "Category created successfully."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @category.update(category_params)
      redirect_to business_categories_path(@business),
                  notice: "Category updated successfully."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @category.destroy
      redirect_to business_categories_path(@business),
                  notice: "Category deleted successfully."
    else
      redirect_to business_categories_path(@business),
                  alert: @category.errors.full_messages.to_sentence
    end
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_category
    @category = @business.categories.find(params[:id])
  end

  def category_params
    params.require(:category).permit(:name)
  end
end
