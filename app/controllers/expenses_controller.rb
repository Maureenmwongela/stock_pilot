class ExpensesController < ApplicationController
  before_action :require_login
  before_action :set_business
  before_action :set_expense, only: [:edit, :update, :archive, :restore]

  def index
    @status_filter = params[:status].presence || "active"
    @status_filter = "active" unless %w[active archived].include?(@status_filter)

    expenses = @business.expenses

    @expenses = if @status_filter == "archived"
                  expenses.archived
                else
                  expenses.active
                end

    @expenses = @expenses.order(expense_date: :desc, created_at: :desc)

    @category_filter = params[:category].presence || "all"

    if Expense::CATEGORIES.include?(@category_filter)
      @expenses = @expenses.where(category: @category_filter) unless @category_filter == "all"
    else
      @category_filter = "all"
    end

    active_expenses = expenses.active

    @expenses_count = active_expenses.count
    @total_expenses = active_expenses.sum(:amount)

    @monthly_expenses = active_expenses
      .where(expense_date: Date.current.beginning_of_month..Date.current.end_of_month)
      .sum(:amount)
  end

  def new
    @expense = @business.expenses.new(expense_date: Date.current)
  end

  def create
    @expense = @business.expenses.new(expense_params)
    @expense.user = current_user

    if @expense.save
      redirect_to business_expenses_path(@business),
                  notice: "Expense recorded successfully."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @expense.update(expense_params)
      redirect_to business_expenses_path(@business),
                  notice: "Expense updated successfully."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def archive
    @expense.archive!

    redirect_to business_expenses_path(@business),
                notice: "Expense archived successfully."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to business_expenses_path(@business),
                alert: e.record.errors.full_messages.to_sentence
  end

  def restore
    @expense.restore!

    redirect_to business_expenses_path(@business, status: "archived"),
                notice: "Expense restored successfully."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to business_expenses_path(@business, status: "archived"),
                alert: e.record.errors.full_messages.to_sentence
  end

  private

  def set_business
    @business = current_user.businesses.find(params[:business_id])
  end

  def set_expense
    @expense = @business.expenses.find(params[:id])
  end

  def expense_params
    params.require(:expense).permit(
      :title,
      :category,
      :amount,
      :expense_date,
      :description
    )
  end
end