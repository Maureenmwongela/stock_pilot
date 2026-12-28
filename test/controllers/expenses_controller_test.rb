require "test_helper"

class ExpensesControllerTest < ActionDispatch::IntegrationTest
  test "should require login to access expenses" do
    get business_expenses_path(businesses(:one))

    assert_redirected_to login_path
  end

  test "should display active business expenses by default" do
    sign_in(users(:one))

    get business_expenses_path(businesses(:one))

    assert_response :success
    assert_select "h1", /Expenses/
    assert_select "td", text: "Shop rent"
  end

  test "should create a valid expense" do
    sign_in(users(:one))

    assert_difference("Expense.count", 1) do
      post business_expenses_path(businesses(:one)), params: {
        expense: {
          title: "Electricity bill",
          category: "utilities",
          amount: 3000,
          expense_date: Date.current,
          description: "Monthly electricity"
        }
      }
    end

    assert_redirected_to business_expenses_path(businesses(:one))

    expense = Expense.order(:created_at).last
    assert_equal users(:one).id, expense.user_id
    assert_equal businesses(:one).id, expense.business_id
  end

  test "should not create an expense with invalid data" do
    sign_in(users(:one))

    assert_no_difference("Expense.count") do
      post business_expenses_path(businesses(:one)), params: {
        expense: {
          title: "",
          category: "invalid",
          amount: -100,
          expense_date: nil
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "should filter active expenses by category" do
    sign_in(users(:one))

    get business_expenses_path(businesses(:one)),
        params: { category: "rent" }

    assert_response :success
    assert_select "td", text: "Shop rent"
    assert_select "td", text: "Staff salaries", count: 0
  end

  test "should edit an expense" do
    sign_in(users(:one))
    expense = expenses(:one)

    patch business_expense_path(businesses(:one), expense), params: {
      expense: { title: "Updated shop rent", amount: 18000 }
    }

    assert_redirected_to business_expenses_path(businesses(:one))

    expense.reload
    assert_equal "Updated shop rent", expense.title
    assert_equal 18000, expense.amount
  end

  test "should not edit another user's expense" do
    sign_in(users(:one))
    expense = expenses(:two)

    patch business_expense_path(businesses(:two), expense), params: {
      expense: { title: "Unauthorized change" }
    }

    assert_response :not_found
    assert_equal "Staff salaries", expense.reload.title
  end

  test "should archive an expense instead of deleting it" do
    sign_in(users(:one))
    expense = expenses(:one)

    assert_no_difference("Expense.count") do
      patch archive_business_expense_path(businesses(:one), expense)
    end

    assert_redirected_to business_expenses_path(businesses(:one))
    assert expense.reload.archived?
  end

  test "should exclude archived expenses from the active list" do
    sign_in(users(:one))
    expense = expenses(:one)
    expense.archive!

    get business_expenses_path(businesses(:one))

    assert_response :success
    assert_select "td", text: "Shop rent", count: 0
  end

  test "should display archived expenses in the archived list" do
    sign_in(users(:one))
    expense = expenses(:one)
    expense.archive!

    get business_expenses_path(businesses(:one)),
        params: { status: "archived" }

    assert_response :success
    assert_select "td", text: "Shop rent"
  end

  test "should restore an archived expense" do
    sign_in(users(:one))
    expense = expenses(:one)
    expense.archive!

    patch restore_business_expense_path(businesses(:one), expense)

    assert_redirected_to business_expenses_path(
      businesses(:one),
      status: "archived"
    )

    assert_nil expense.reload.archived_at
  end

  test "should not archive another user's expense" do
    sign_in(users(:one))
    expense = expenses(:two)

    patch archive_business_expense_path(businesses(:two), expense)

    assert_response :not_found
    assert_not expense.reload.archived?
  end

  test "should not restore another user's expense" do
    sign_in(users(:one))
    expense = expenses(:two)
    expense.archive!

    patch restore_business_expense_path(businesses(:two), expense)

    assert_response :not_found
    assert expense.reload.archived?
  end

  test "should not allow changing expense ownership" do
    sign_in(users(:one))
    expense = expenses(:one)

    patch business_expense_path(businesses(:one), expense), params: {
      expense: {
        title: "Updated rent",
        business_id: businesses(:two).id,
        user_id: users(:two).id
      }
    }

    assert_redirected_to business_expenses_path(businesses(:one))

    expense.reload
    assert_equal businesses(:one).id, expense.business_id
    assert_equal users(:one).id, expense.user_id
    assert_equal "Updated rent", expense.title
  end
end
