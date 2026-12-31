
require "test_helper"

class SaleTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)

    service = Sales::Create.new(
      business: @business,
      user: @user,
      items: [{ product_id: @product.id, quantity: 1 }],
      discount_amount: "0.00",
      payment_amount: "0.00"
    )

    raise service.errors.join(", ") unless service.call

    @sale = service.sale
  end

  test "new sale should have an unpaid balance" do
    assert_equal "unpaid", @sale.status
    assert_equal BigDecimal("9.99"), @sale.balance_due
    assert_equal BigDecimal("0"), @sale.amount_paid
  end

  test "should update status when partially paid" do
    @sale.sale_payments.create!(
      user: @user,
      amount: BigDecimal("4.00"),
      payment_method: "cash",
      paid_at: Time.current
    )

    @sale.refresh_payment_status!

    assert_equal "partially_paid", @sale.status
    assert_equal BigDecimal("4.00"), @sale.amount_paid
    assert_equal BigDecimal("5.99"), @sale.balance_due
  end

  test "should update status when fully paid" do
    @sale.sale_payments.create!(
      user: @user,
      amount: BigDecimal("9.99"),
      payment_method: "cash",
      paid_at: Time.current
    )

    @sale.refresh_payment_status!

    assert_equal "completed", @sale.status
    assert_equal BigDecimal("0"), @sale.balance_due
  end

  test "should not change cancelled sale status" do
    @sale.update!(status: "cancelled")

    @sale.refresh_payment_status!

    assert_equal "cancelled", @sale.reload.status
  end

  test "should reject a total that does not match subtotal minus discount" do
    @sale.total_amount = BigDecimal("8.99")

    assert_not @sale.valid?
    assert_includes @sale.errors[:total_amount],
                    "must equal subtotal minus discount"
  end
  test "overdue scope includes unpaid sales past their due date" do
    @sale.update!(due_date: 2.days.ago.to_date)

    assert_includes Sale.overdue, @sale
    assert @sale.overdue?
  end

  test "overdue scope includes partially paid sales with a balance" do
    @sale.update!(due_date: 2.days.ago.to_date)

    @sale.sale_payments.create!(
      user: @user,
      amount: BigDecimal("4.00"),
      payment_method: "cash",
      paid_at: Time.current
    )

    @sale.refresh_payment_status!

    assert_includes Sale.overdue, @sale
  end

  test "overdue scope excludes fully paid sales" do
    @sale.update!(due_date: 2.days.ago.to_date)

    @sale.sale_payments.create!(
      user: @user,
      amount: BigDecimal("9.99"),
      payment_method: "cash",
      paid_at: Time.current
    )

    @sale.refresh_payment_status!

    assert_not_includes Sale.overdue, @sale
  end

  test "overdue scope excludes cancelled sales" do
    @sale.update!(
      due_date: 2.days.ago.to_date,
      status: "cancelled"
    )

    assert_not_includes Sale.overdue, @sale
  end

  test "overdue scope excludes sales without a due date" do
    @sale.update!(due_date: nil)

    assert_not_includes Sale.overdue, @sale
  end
end
