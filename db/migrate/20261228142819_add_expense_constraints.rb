class AddExpenseConstraints < ActiveRecord::Migration[7.1]
  def change
    add_check_constraint :expenses,
                         "amount > 0",
                         name: "expenses_amount_positive"

    add_check_constraint :expenses,
                         "category IN ('rent', 'salaries', 'utilities', 'transport', 'marketing', 'maintenance', 'supplies', 'taxes', 'insurance', 'other')",
                         name: "expenses_category_valid"
  end
end