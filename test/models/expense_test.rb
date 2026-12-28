require "test_helper"

class ExpenseTest < ActiveSupport::TestCase
  test "valid expense is saved" do
    expense = expenses(:one)

    assert expense.valid?
    assert expense.save
  end

  test "requires a title" do
    expense = expenses(:one)
    expense.title = nil

    assert_not expense.valid?
    assert_includes expense.errors[:title], "can't be blank"
  end

  test "requires a valid category" do
    expense = expenses(:one)
    expense.category = "invalid"

    assert_not expense.valid?
    assert_includes expense.errors[:category], "is not included in the list"
  end

  test "requires a positive amount" do
    expense = expenses(:one)
    expense.amount = 0

    assert_not expense.valid?
  end

  test "requires an expense date" do
    expense = expenses(:one)
    expense.expense_date = nil

    assert_not expense.valid?
    assert_includes expense.errors[:expense_date], "can't be blank"
  end

  test "user must belong to the expense business" do
    expense = expenses(:one)
    expense.user = users(:two)

    assert_not expense.valid?
    assert_includes expense.errors[:user], "must belong to this business"
  end

  test "rejects negative amounts" do
    expense = expenses(:one)
    expense.amount = -100

    assert_not expense.valid?
  end
  test "rejects amounts with more than two decimal places" do
    expense = expenses(:one)
    expense.amount = BigDecimal("125.456")

    assert_not expense.valid?
    assert_includes expense.errors[:amount],
                    "must have no more than two decimal places"
  end
end
