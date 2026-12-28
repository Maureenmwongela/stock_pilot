require "test_helper"

class PurchasingReportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)

    sign_in(@user)
  end

  test "should get purchasing reports" do
    get business_purchasing_reports_path(@business)

    assert_response :success
    assert_select "h1", /Purchasing Reports/
  end

  test "should filter reports by date range" do
    get business_purchasing_reports_path(
      @business,
      start_date: Date.current.beginning_of_month,
      end_date: Date.current
    )

    assert_response :success
  end

  test "should display purchase status breakdown" do
    get business_purchasing_reports_path(@business)

    assert_response :success
    assert_select "body", /Draft/
  end

  test "should not access another user's purchasing reports" do
    get business_purchasing_reports_path(businesses(:two))

    assert_response :not_found
  end

  test "should redirect unauthenticated users" do
    delete logout_path

    get business_purchasing_reports_path(@business)

    assert_redirected_to login_path
  end

  test "should handle a reversed date range" do
    get business_purchasing_reports_path(
      @business,
      start_date: Date.current,
      end_date: Date.current.beginning_of_month - 1.day
    )

    assert_response :success
  end
  test "reports committed purchases payments receipts and outstanding balances" do
    purchase = purchases(:one)
    purchase.update!(status: "ordered")

    SupplierPayment.create!(
      purchase: purchase,
      user: @user,
      amount: 100.00,
      payment_method: "cash",
      paid_at: Time.current
    )

    receipt = purchase.purchase_receipts.create!(
      user: @user,
      receipt_number: "REC-REPORT-001",
      received_at: Time.current
    )

    receipt.purchase_receipt_items.create!(
      purchase_item: purchase.purchase_items.first,
      quantity_received: 1
    )

    get business_purchasing_reports_path(
      @business,
      start_date: Date.current.beginning_of_month,
      end_date: Date.current
    )

    assert_response :success

    assert_select "body", /Committed Purchases/
    assert_select "body", /KES 900\.00/
    assert_select "body", /KES 100\.00/
    assert_select "body", /KES 9\.99/
    assert_select "body", /KES 800\.00/
  end
end
